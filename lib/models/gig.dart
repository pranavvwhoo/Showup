import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/gig_categories.dart';
import 'user_location.dart';

class Gig {
  final String id;
  final String vendorId;
  final String title;
  final String description;
  final double payout;
  final UserLocation vendorLocation;
  final DateTime createdAt;
  final DateTime? gigDateTime;   // vendor-set gig date & time
  final String status;
  final String expectations;
  final List<String> extraQuestions;
  final String category;
  final bool femaleOnly;

  Gig({
    required this.id,
    required this.vendorId,
    required this.title,
    required this.description,
    required this.payout,
    required this.vendorLocation,
    required this.createdAt,
    this.gigDateTime,
    this.status = 'open',
    this.expectations = '',
    this.extraQuestions = const [],
    this.category = 'events',
    this.femaleOnly = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vendorId': vendorId,
      'title': title,
      'description': description,
      'payout': payout,
      'vendorLocation': vendorLocation.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'gigDateTime': gigDateTime != null ? Timestamp.fromDate(gigDateTime!) : null,
      'status': status,
      'expectations': expectations,
      'extraQuestions': extraQuestions,
      'category': category,
      'femaleOnly': femaleOnly,
    };
  }

  factory Gig.fromMap(Map<String, dynamic> map) {
    DateTime createdAt = DateTime.now();
    final raw = map['createdAt'];
    if (raw is Timestamp) {
      createdAt = raw.toDate();
    } else if (raw is DateTime) {
      createdAt = raw;
    }

    // Parse gigDateTime if present
    DateTime? gigDateTime;
    final rawGig = map['gigDateTime'];
    if (rawGig is Timestamp) gigDateTime = rawGig.toDate();
    else if (rawGig is DateTime) gigDateTime = rawGig;

    return Gig(
      id: map['id']?.toString() ?? '',
      vendorId: map['vendorId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      payout: (map['payout'] ?? map['pay'] ?? 0).toDouble(),
      vendorLocation: UserLocation.fromMap(
        Map<String, dynamic>.from(map['vendorLocation'] ?? {}),
      ),
      createdAt: createdAt,
      gigDateTime: gigDateTime,
      status: map['status']?.toString() ?? 'open',
      expectations: map['expectations']?.toString() ?? '',
      extraQuestions: List<String>.from(map['extraQuestions'] ?? []),
      category: GigCategories.resolveFromGig(map),
      femaleOnly: map['femaleOnly'] == true,
    );
  }
}
