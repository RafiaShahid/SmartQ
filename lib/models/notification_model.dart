import 'package:cloud_firestore/cloud_firestore.dart';

// Represents an in-app notification in /notifications/{notifId}
class AppNotification {
  final String id;
  final String uid;
  final String orgId;
  final String tokenId;
  final String title;
  final String body;
  final String type; // 'turn_near', 'accepted', 'preparing', 'ready', 'completed'
  final bool read;
  final Timestamp? createdAt;

  const AppNotification({
    required this.id,
    required this.uid,
    required this.orgId,
    required this.tokenId,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      uid: (data['uid'] ?? '') as String,
      orgId: (data['orgId'] ?? '') as String,
      tokenId: (data['tokenId'] ?? '') as String,
      title: (data['title'] ?? '') as String,
      body: (data['body'] ?? '') as String,
      type: (data['type'] ?? 'info') as String,
      read: (data['read'] ?? false) as bool,
      createdAt: data['createdAt'] as Timestamp?,
    );
  }
}
