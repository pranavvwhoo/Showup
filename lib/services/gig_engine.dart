import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';

import '../constants/gig_categories.dart';
import '../models/gig.dart';
import '../models/gig_application.dart';
import '../models/user_location.dart';
import 'cloudinary_service.dart';
import 'location_service.dart';
import 'notification_service.dart';

class GigEngine {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final Uuid _uuid = const Uuid();

  // ----- LOCATION UTILS -----

  /// Fetches the current location of the user (Vendor or Applicant)
  Future<UserLocation?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final address = await LocationService.addressFromCoordinates(
      position.latitude,
      position.longitude,
    );
    return UserLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      address: address ?? '',
    );
  }

  // ----- VENDOR ACTIONS -----

  /// Creates a new gig for the vendor.
  /// Pass [explicitLocation] from the map picker; GPS is used as fallback.
  Future<bool> createGig({
    required String vendorId,
    required String title,
    required String description,
    required double payout,
    required String expectations,
    required List<String> extraQuestions,
    required String category,
    bool femaleOnly = false,
    UserLocation? explicitLocation,
    DateTime? gigDateTime,
  }) async {
    try {
      // 1. Resolve location
      UserLocation? location = explicitLocation ?? await getCurrentLocation();
      if (location == null) {
        throw Exception('Location is required to create a gig.');
      }

      // 2. Create Gig object
      final String gigId = _uuid.v4();
      Gig newGig = Gig(
        id: gigId,
        vendorId: vendorId,
        title: title,
        description: description,
        payout: payout,
        vendorLocation: location,
        createdAt: DateTime.now(),
        gigDateTime: gigDateTime,
        expectations: expectations,
        extraQuestions: extraQuestions,
        category: GigCategories.normalizeId(category),
        femaleOnly: femaleOnly,
      );

      // 3. Save to Firestore
      await _firestore.collection('gigs').doc(gigId).set(newGig.toMap());
      
      await NotificationService.sendNotification(
        userId: vendorId,
        title: 'Gig Posted',
        body: 'Your gig "$title" is now live.',
        type: 'gig_created',
        referenceId: gigId,
      );

      return true;
    } catch (e) {
      debugPrint('Error creating gig: $e');
      return false;
    }
  }

  /// Vendor gets their own created gigs
  Stream<List<Gig>> getVendorGigs(String vendorId) {
    return _firestore
        .collection('gigs')
        .where('vendorId', isEqualTo: vendorId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => Gig.fromMap(doc.data()))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  /// Vendor checks applications for a specific gig (includes applicant photo and location)
  Stream<List<GigApplication>> getApplicationsForGig(String gigId) {
    return _firestore
        .collection('applications')
        .where('gigId', isEqualTo: gigId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            return GigApplication.fromMap(data, docId: doc.id);
          }).toList();
          list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
          return list;
        });
  }

  /// Vendor updates application status (e.g., 'accepted', 'rejected')
  Future<void> updateApplicationStatus(
    String applicationId,
    String newStatus,
  ) async {
    await _firestore.collection('applications').doc(applicationId).update({
      'status': newStatus,
    });
  }

  /// Vendor accepts application, enforcing the 5 matches/day limit for the Hustlr
  Future<String?> acceptApplication(
    String applicationId,
    String hustlrId,
  ) async {
    try {
      final doc = await _firestore.collection('hustlrs').doc(hustlrId).get();
      final data = doc.data() ?? {};
      int matchesToday = data['matchesToday'] ?? 0;
      String lastMatchDate = data['lastMatchDate'] ?? '';

      final today = DateTime.now().toIso8601String().split('T')[0];
      if (lastMatchDate != today) {
        matchesToday = 0; // Reset for new day
      }

      if (matchesToday >= 5) {
        return 'This Hustlr has reached their daily match limit (5).';
      }

      WriteBatch batch = _firestore.batch();
      batch.update(_firestore.collection('applications').doc(applicationId), {
        'status': 'accepted',
      });
      batch.update(_firestore.collection('hustlrs').doc(hustlrId), {
        'matchesToday': matchesToday + 1,
        'lastMatchDate': today,
      });
      await batch.commit();

      await NotificationService.sendNotification(
        userId: hustlrId,
        title: 'You got shortlisted! 🎉',
        body: 'A vendor shortlisted your application.',
        type: 'shortlist',
        referenceId: applicationId,
      );

      return null;
    } catch (e) {
      return 'Error: $e';
    }
  }

  // ----- APPLICANT ACTIONS -----

  /// Applicant applies for a gig, uploads their photo to Cloudflare
  Future<bool> applyForGig({
    required String gigId,
    required String applicantId,
    required File applicantPhoto,
    required List<String> answers,
  }) async {
    try {
      // 1. Setup Applicant Location
      UserLocation? location = await getCurrentLocation();
      if (location == null) {
        throw Exception('Location is required to apply for a gig.');
      }

      // 2. Upload Photo to Cloudinary Storage
      String? photoUrl = await _cloudinaryService.uploadPhoto(applicantPhoto);
      if (photoUrl == null) {
        throw Exception('Failed to upload applicant photo to Cloudinary.');
      }

      // 3. Resolve applicant name from hustlrs collection (do not trust UI input)
      final hustlrDoc = await _firestore
          .collection('hustlrs')
          .doc(applicantId)
          .get();
      final hustlrData = hustlrDoc.data() ?? {};
      final String resolvedName = hustlrData['name'] ?? (applicantId);

      // 4. Create Application object
      final String applicationId = _uuid.v4();
      GigApplication application = GigApplication(
        id: applicationId,
        gigId: gigId,
        applicantId: applicantId,
        applicantName: resolvedName,
        applicantPhotoUrl: photoUrl,
        applicantLocation: location,
        coverLetter: '',
        appliedAt: DateTime.now(),
        answers: answers,
      );

      // 4. Save to Firestore
      await _firestore
          .collection('applications')
          .doc(applicationId)
          .set(application.toMap());

      // Notify the Hustlr
      await NotificationService.sendNotification(
        userId: applicantId,
        title: 'Application Sent',
        body: 'You successfully applied for a gig.',
        type: 'application_sent',
        referenceId: gigId,
      );

      // Notify the Vendor
      final gigDoc = await _firestore.collection('gigs').doc(gigId).get();
      if (gigDoc.exists) {
        final vendorId = gigDoc.data()?['vendorId'];
        final gigTitle = gigDoc.data()?['title'] ?? 'a gig';
        if (vendorId != null) {
          await NotificationService.sendNotification(
            userId: vendorId.toString(),
            title: 'New Application',
            body: '$resolvedName applied for "$gigTitle".',
            type: 'new_application',
            referenceId: gigId,
          );
        }
      }

      return true;
    } catch (e) {
      debugPrint('Error applying for gig: $e');
      return false;
    }
  }

  /// Applicant can get their own applications
  Stream<List<GigApplication>> getMyApplications(String applicantId) {
    return _firestore
        .collection('applications')
        .where('applicantId', isEqualTo: applicantId)
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GigApplication.fromMap(doc.data()))
              .toList(),
        );
  }
}
