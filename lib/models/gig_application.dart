import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_location.dart';

class GigApplication {
  final String id;
  final String gigId;
  final String applicantId;
  final String applicantName;
  final String applicantPhotoUrl;
  final UserLocation applicantLocation;
  final String coverLetter;
  final DateTime appliedAt;
  final String status; // 'pending', 'accepted', 'rejected'
  final List<String> answers;

  GigApplication({
    required this.id,
    required this.gigId,
    required this.applicantId,
    required this.applicantName,
    required this.applicantPhotoUrl,
    required this.applicantLocation,
    required this.coverLetter,
    required this.appliedAt,
    this.status = 'pending',
    this.answers = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'gigId': gigId,
      'applicantId': applicantId,
      'applicantName': applicantName,
      'applicantPhotoUrl': applicantPhotoUrl,
      'applicantLocation': applicantLocation.toMap(),
      'coverLetter': coverLetter,
      'appliedAt': Timestamp.fromDate(appliedAt),
      'status': status,
      'answers': answers,
    };
  }

  factory GigApplication.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime appliedAtParsed = DateTime.now();
    final raw = map['appliedAt'];
    if (raw is Timestamp) {
      appliedAtParsed = raw.toDate();
    } else if (raw is DateTime) {
      appliedAtParsed = raw;
    }

    final locationRaw = map['applicantLocation'];
    final locationMap = locationRaw is Map
        ? Map<String, dynamic>.from(locationRaw)
        : <String, dynamic>{};

    return GigApplication(
      id: map['id']?.toString() ?? docId ?? '',
      gigId: map['gigId']?.toString() ?? '',
      applicantId: map['applicantId']?.toString() ?? '',
      applicantName: map['applicantName']?.toString() ?? 'Applicant',
      applicantPhotoUrl: map['applicantPhotoUrl']?.toString() ?? '',
      applicantLocation: UserLocation.fromMap(locationMap),
      coverLetter: map['coverLetter']?.toString() ?? '',
      appliedAt: appliedAtParsed,
      status: map['status']?.toString() ?? 'pending',
      answers: List<String>.from(map['answers'] ?? []),
    );
  }
}
