import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime createdAt;
  final String? gigId;
  final String? applicationId;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
    this.gigId,
    this.applicationId,
  });

  factory AppNotification.fromFirestore(String id, Map<String, dynamic> data) {
    DateTime created = DateTime.now();
    final raw = data['createdAt'];
    if (raw is Timestamp) created = raw.toDate();

    return AppNotification(
      id: id,
      userId: data['userId']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      type: data['type']?.toString() ?? 'general',
      read: data['read'] == true,
      createdAt: created,
      gigId: data['gigId']?.toString(),
      applicationId: data['applicationId']?.toString(),
    );
  }
}
