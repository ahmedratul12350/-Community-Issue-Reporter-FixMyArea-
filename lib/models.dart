import 'package:cloud_firestore/cloud_firestore.dart';

const issueCategories = [
  'Road',
  'Lighting',
  'Waste',
  'Water',
  'Safety',
  'Other',
];
const issueStatuses = [
  'reported',
  'acknowledged',
  'inProgress',
  'resolved',
  'rejected',
];
const seededAreas = ['Central', 'Northside', 'Riverside', 'West End'];

String statusLabel(String status) => switch (status) {
      'reported' => 'Reported',
      'acknowledged' => 'Acknowledged',
      'inProgress' => 'In Progress',
      'resolved' => 'Resolved',
      'rejected' => 'Rejected',
      _ => status,
    };

class Issue {
  const Issue({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.areaId,
    required this.areaName,
    required this.landmark,
    required this.reporterName,
    required this.isAnonymous,
    required this.status,
    required this.priority,
    required this.upvoteCount,
    required this.commentCount,
    required this.duplicateOf,
    required this.createdAt,
    required this.updatedAt,
    required this.statusChangedAt,
    required this.resolvedAt,
    this.location,
  });

  final String id, title, description, category, areaId, areaName, landmark;
  final String reporterName, status, priority, duplicateOf;
  final bool isAnonymous;
  final int upvoteCount, commentCount;
  final DateTime createdAt, updatedAt;
  final DateTime statusChangedAt;
  final DateTime? resolvedAt;
  final GeoPoint? location;

  factory Issue.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Issue.fromMap(doc.id, doc.data()!);
  }

  factory Issue.fromMap(String id, Map<String, dynamic> data) {
    DateTime date(String key) =>
        (data[key] as Timestamp?)?.toDate() ?? DateTime.now();
    return Issue(
      id: id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      areaId: data['areaId'] as String? ?? '',
      areaName: data['areaName'] as String? ?? 'Unknown',
      landmark: data['landmark'] as String? ?? '',
      reporterName: data['reporterName'] as String? ?? '',
      isAnonymous: data['isAnonymous'] as bool? ?? false,
      status: data['status'] as String? ?? 'reported',
      priority: data['priority'] as String? ?? 'medium',
      upvoteCount: data['upvoteCount'] as int? ?? 0,
      commentCount: data['commentCount'] as int? ?? 0,
      duplicateOf: data['duplicateOf'] as String? ?? '',
      createdAt: date('createdAt'),
      updatedAt: date('updatedAt'),
      statusChangedAt: date('statusChangedAt'),
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
      location:
          data['location'] is GeoPoint ? data['location'] as GeoPoint : null,
    );
  }
}

class Area {
  const Area(this.id, this.name);
  final String id;
  final String name;
}

class IssueComment {
  const IssueComment({
    required this.id,
    required this.authorName,
    required this.text,
    required this.createdAt,
    required this.isAdmin,
    required this.reopenRequested,
  });

  final String id, authorName, text;
  final DateTime createdAt;
  final bool isAdmin, reopenRequested;

  factory IssueComment.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return IssueComment(
      id: doc.id,
      authorName: data['authorName'] as String? ?? 'Unknown',
      text: data['text'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isAdmin: data['isAdmin'] as bool? ?? false,
      reopenRequested: data['reopenRequested'] as bool? ?? false,
    );
  }
}
