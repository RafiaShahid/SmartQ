import 'package:cloud_firestore/cloud_firestore.dart';

// Cafe order stages in order
const cafeStages = ['generated', 'accepted', 'preparing', 'ready'];

String stageLabel(String stage) {
  switch (stage) {
    case 'accepted':
      return 'Order Accepted';
    case 'preparing':
      return 'Preparing';
    case 'ready':
      return 'Ready for Pickup';
    default:
      return 'Token Generated';
  }
}

// Represents a token document in /tokens/{tokenId}
class TokenModel {
  final String id;
  final String orgId;
  final String orgName;
  final String service;
  final String queueId;
  final String uid;
  final int number;
  final String date;
  final String status; // 'waiting', 'serving', 'done', 'skipped', 'cancelled'
  final bool checkedIn;
  final String? items;
  final int? total;
  final String? orderStage; // For cafes: 'generated', 'accepted', 'preparing', 'ready'
  final Timestamp? createdAt; // Server timestamp so countdown never resets on refresh

  const TokenModel({
    required this.id,
    required this.orgId,
    required this.orgName,
    required this.service,
    required this.queueId,
    required this.uid,
    required this.number,
    required this.date,
    required this.status,
    required this.checkedIn,
    this.items,
    this.total,
    this.orderStage,
    this.createdAt,
  });

  factory TokenModel.fromMap(String id, Map<String, dynamic> data) {
    return TokenModel(
      id: id,
      orgId: (data['orgId'] ?? '') as String,
      orgName: (data['orgName'] ?? '') as String,
      service: (data['service'] ?? '') as String,
      queueId: (data['queueId'] ?? '') as String,
      uid: (data['uid'] ?? '') as String,
      number: ((data['number'] ?? 0) as num).toInt(),
      date: (data['date'] ?? '') as String,
      status: (data['status'] ?? 'waiting') as String,
      checkedIn: (data['checkedIn'] ?? false) as bool,
      items: data['items'] as String?,
      total: data['total'] == null ? null : (data['total'] as num).toInt(),
      orderStage: data['orderStage'] as String?,
      createdAt: data['createdAt'] as Timestamp?,
    );
  }

  bool get isCafeOrder => items != null || orderStage != null;

  String get effectiveStage =>
      orderStage ?? (status == 'done' ? 'ready' : 'generated');

  bool isLive(String todayDate) =>
      (status == 'waiting' || status == 'serving') && date == todayDate;
}
