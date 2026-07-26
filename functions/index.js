const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { onRequest } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const gigTypesConfig = require("./config/gig_types.json");

initializeApp();

const db = getFirestore();
const messaging = getMessaging();

async function getFcmToken(collection, userId) {
  if (!userId) return null;
  const doc = await db.collection(collection).doc(userId).get();
  const token = doc.data()?.fcmToken;
  return token && token.length > 0 ? token : null;
}

async function saveInAppNotification(userId, title, body, type, extra = {}) {
  if (!userId) return;
  await db.collection("notifications").add({
    userId,
    title,
    body,
    type,
    read: false,
    createdAt: FieldValue.serverTimestamp(),
    ...extra,
  });
}

async function sendPush(token, title, body, data = {}) {
  if (!token) return;
  try {
    await messaging.send({
      token,
      notification: { title, body },
      data,
      android: {
        priority: "high",
        notification: { channelId: "showup_notifications" },
      },
    });
  } catch (err) {
    console.error("FCM send failed:", err.message);
  }
}

/** Seed or refresh gig type config used by category filters. */
exports.ensureGigTypesConfig = onRequest(async (req, res) => {
  try {
    const ref = db.collection("config").doc("gig_types");
    const snap = await ref.get();
    if (!snap.exists) {
      await ref.set(gigTypesConfig);
      res.json({ ok: true, created: true });
      return;
    }
    res.json({ ok: true, created: false, exists: true });
  } catch (err) {
    console.error("ensureGigTypesConfig failed:", err.message);
    res.status(500).json({ ok: false, error: err.message });
  }
});

/** Normalize legacy gig type fields when a gig is created. */
exports.onGigCreated = onDocumentCreated("gigs/{gigId}", async (event) => {
  const data = event.data?.data();
  if (!data) return;

  const updates = {};
  const raw =
    data.category ||
    data.type ||
    data.gigType ||
    data.eventType ||
    data.gig_type ||
    "";
  const normalized = normalizeGigCategory(raw, data.title || "");
  if (normalized && data.category !== normalized) {
    updates.category = normalized;
  }
  if (Object.keys(updates).length > 0) {
    await event.data.ref.update(updates);
  }
});

function normalizeGigCategory(raw, title) {
  const s = (raw || "").toString().trim().toLowerCase().replace(/ /g, "_");
  if (s.includes("wedding")) return "weddings";
  if (s === "event" || s === "events") return "events";
  if (s === "promo" || s === "promotion" || s === "promotions") return "promo";
  if (s === "expo" || s === "expos" || s === "exhibition") return "expos";
  if (s === "show" || s === "shows" || s === "concert") return "shows";
  if (s) return s;

  const t = (title || "").toLowerCase();
  const rules = gigTypesConfig.types || [];
  for (const type of rules) {
    const keywords = type.keywords || [];
    for (const kw of keywords) {
      if (t.includes(kw)) return type.id;
    }
  }
  return "events";
}

/** Notify vendor when a hustlr applies to their gig. */
exports.onApplicationCreated = onDocumentCreated(
  "applications/{applicationId}",
  async (event) => {
    const app = event.data?.data();
    if (!app) return;

    const gigDoc = await db.collection("gigs").doc(app.gigId).get();
    if (!gigDoc.exists) return;

    const vendorId = gigDoc.data().vendorId;
    const gigTitle = gigDoc.data().title || "your gig";
    const title = "New Application";
    const body = `${app.applicantName} applied for "${gigTitle}".`;
    const extra = {
      gigId: app.gigId,
      applicationId: event.params.applicationId,
    };

    await saveInAppNotification(vendorId, title, body, "new_application", extra);

    const token = await getFcmToken("vendors", vendorId);
    await sendPush(token, title, body, {
      type: "new_application",
      ...extra,
    });
  }
);

/** Notify hustlr when vendor shortlists (accepts) them. */
exports.onApplicationShortlisted = onDocumentUpdated(
  "applications/{applicationId}",
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (!before || !after) return;
    if (before.status === after.status) return;
    if (after.status !== "accepted") return;

    const gigDoc = await db.collection("gigs").doc(after.gigId).get();
    const gigTitle = gigDoc.exists ? gigDoc.data().title : "a gig";
    const title = "You're Shortlisted";
    const body = `Congratulations! You've been selected for "${gigTitle}".`;
    const extra = {
      gigId: after.gigId,
      applicationId: event.params.applicationId,
    };

    await saveInAppNotification(
      after.applicantId,
      title,
      body,
      "shortlisted",
      extra
    );

    const token = await getFcmToken("hustlrs", after.applicantId);
    await sendPush(token, title, body, {
      type: "shortlisted",
      ...extra,
    });
  }
);
