import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';
import '../models/menu_item.dart';
import '../models/notification_model.dart';
import '../models/org.dart';
import '../models/queue_state.dart';
import '../models/service_item.dart';
import '../models/token_model.dart';
import '../theme.dart';

String todayDate() => DateTime.now().toIso8601String().substring(0, 10);
String buildQueueId(String orgId, String serviceId) =>
    '${orgId}_${serviceId}_${todayDate()}';

// Handles all Cloud Firestore reads, streams, batches, and transactions
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // --- Users & Staff Requests ---

  Stream<AppUser?> watchUser(String uid) => _db
      .doc('users/$uid')
      .snapshots()
      .map((s) => s.data() == null ? null : AppUser.fromMap(s.id, s.data()!));

  Stream<List<AppUser>> watchStaffRequests(String orgId) => _db
      .collection('users')
      .where('orgId', isEqualTo: orgId)
      .where('role', isEqualTo: 'staff')
      .snapshots()
      .map((s) => s.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());

  Future<void> requestStaffOrg(String uid, String orgId) => _db
      .doc('users/$uid')
      .update({'orgId': orgId, 'status': 'pending'});

  Future<void> updateStaffStatus(String uid, String status) =>
      _db.doc('users/$uid').update({'status': status});

  // --- Organizations, Services & Menu ---

  Stream<List<Org>> watchOrgs() => _db
      .collection('orgs')
      .snapshots()
      .map((s) => s.docs.map((d) => Org.fromMap(d.id, d.data())).toList());

  Stream<Org?> watchOrg(String orgId) => _db
      .doc('orgs/$orgId')
      .snapshots()
      .map((s) => s.data() == null ? null : Org.fromMap(s.id, s.data()!));

  Stream<List<ServiceItem>> watchServices(String orgId) => _db
      .collection('orgs/$orgId/services')
      .snapshots()
      .map((s) =>
          s.docs.map((d) => ServiceItem.fromMap(d.id, d.data())).toList());

  Future<void> addService(String orgId, String name, int limit) =>
      _db.collection('orgs/$orgId/services').add({'name': name, 'limit': limit});

  Future<void> deleteService(String orgId, String serviceId) =>
      _db.doc('orgs/$orgId/services/$serviceId').delete();

  Stream<List<MenuItem>> watchMenu(String orgId, {bool availableOnly = false}) {
    Query<Map<String, dynamic>> query = _db.collection('orgs/$orgId/menu');
    if (availableOnly) {
      query = query.where('available', isEqualTo: true);
    }
    return query.snapshots().map(
        (s) => s.docs.map((d) => MenuItem.fromMap(d.id, d.data())).toList());
  }

  Future<void> saveMenuItem({
    required String orgId,
    String? itemId,
    required String name,
    required int price,
    required String photo,
    required bool available,
    String category = 'Food',
  }) {
    final ref = itemId == null
        ? _db.collection('orgs/$orgId/menu').doc()
        : _db.doc('orgs/$orgId/menu/$itemId');
    return ref.set({
      'name': name,
      'price': price,
      'photo': photo,
      'available': available,
      'category': category,
    });
  }

  Future<void> deleteMenuItem(String orgId, String itemId) =>
      _db.doc('orgs/$orgId/menu/$itemId').delete();

  // --- Notifications ---

  Stream<List<AppNotification>> watchMyNotifications(String uid) => _db
      .collection('notifications')
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map((s) {
        final list = s.docs
            .map((d) => AppNotification.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) {
          final ta = a.createdAt?.millisecondsSinceEpoch ?? 0;
          final tb = b.createdAt?.millisecondsSinceEpoch ?? 0;
          return tb.compareTo(ta);
        });
        return list;
      });

  Future<void> markNotificationRead(String notifId) =>
      _db.doc('notifications/$notifId').update({'read': true});

  // Uses deterministic ID so the same alert is not duplicated
  Future<void> _sendNotification({
    required String notifId,
    required String uid,
    required String orgId,
    required String tokenId,
    required String title,
    required String body,
    required String type,
  }) {
    return _db.doc('notifications/$notifId').set({
      'uid': uid,
      'orgId': orgId,
      'tokenId': tokenId,
      'title': title,
      'body': body,
      'type': type,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // --- Queues & Tokens ---

  Stream<QueueState?> watchQueue(String queueId) => _db
      .doc('queues/$queueId')
      .snapshots()
      .map((s) => s.data() == null ? null : QueueState.fromMap(s.id, s.data()!));

  Stream<List<TokenModel>> watchMyTokens(String uid) => _db
      .collection('tokens')
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => TokenModel.fromMap(d.id, d.data())).toList());

  Stream<List<TokenModel>> watchOrgTokens(String orgId) => _db
      .collection('tokens')
      .where('orgId', isEqualTo: orgId)
      .snapshots()
      .map((s) => s.docs.map((d) => TokenModel.fromMap(d.id, d.data())).toList());

  Stream<List<TokenModel>> watchQueueTokens(String orgId, String queueId) => _db
      .collection('tokens')
      .where('orgId', isEqualTo: orgId)
      .where('queueId', isEqualTo: queueId)
      .snapshots()
      .map((s) => s.docs.map((d) => TokenModel.fromMap(d.id, d.data())).toList());

  // Transaction ensures two customers never get the same token number
  Future<void> bookToken({
    required String orgId,
    required String orgName,
    required ServiceItem service,
    bool isCafe = false,
    Map<String, dynamic> extra = const {},
  }) {
    final uid = _auth.currentUser!.uid;
    final qid = buildQueueId(orgId, service.id);
    final queueRef = _db.doc('queues/$qid');
    final tokenRef = _db.doc('tokens/${qid}_$uid');

    return _db.runTransaction((tx) async {
      final q = await tx.get(queueRef);
      final t = await tx.get(tokenRef);
      final currentStatus = t.data()?['status'];
      if (currentStatus == 'waiting' || currentStatus == 'serving') {
        throw 'You already have a token here';
      }
      if (q.data()?['paused'] == true) {
        throw 'Queue is paused';
      }
      final next = ((q.data()?['last'] ?? 0) as num).toInt() + 1;
      if (next > service.limit) {
        throw 'Today\'s limit is full';
      }
      if (q.exists) {
        tx.update(queueRef, {'last': next, 'waiting.$next': false});
      } else {
        tx.set(queueRef, {
          'orgId': orgId,
          'serviceId': service.id,
          'last': 1,
          'serving': 0,
          'paused': false,
          'current': null,
          'avg': 10,
          'waiting': {'1': false},
        });
      }
      tx.set(tokenRef, {
        'orgId': orgId,
        'orgName': orgName,
        'service': service.name,
        'queueId': qid,
        'uid': uid,
        'number': next,
        'date': todayDate(),
        'status': 'waiting',
        'checkedIn': false,
        if (isCafe) 'orderStage': 'generated',
        'createdAt': FieldValue.serverTimestamp(),
        ...extra,
      });
    });
  }

  Future<void> cancelToken(TokenModel token) {
    final batch = _db.batch();
    batch.update(_db.doc('tokens/${token.id}'), {'status': 'cancelled'});
    batch.update(_db.doc('queues/${token.queueId}'), {
      'waiting.${token.number}': FieldValue.delete(),
    });
    return batch.commit();
  }

  Future<void> checkInToken(String tokenId) =>
      _db.doc('tokens/$tokenId').update({'checkedIn': true});

  Future<void> togglePriority(String queueId, int number, bool currentlyPriority) =>
      _db.doc('queues/$queueId').update({'waiting.$number': !currentlyPriority});

  Future<void> setQueuePaused(String queueId, bool paused) =>
      _db.doc('queues/$queueId').update({'paused': paused});

  // Updates café order stage and notifies the customer
  Future<void> updateOrderStage(TokenModel token, String stage) async {
    await _db.doc('tokens/${token.id}').update({'orderStage': stage});
    final code = formatTokenCode(token.number, label: token.orgName);
    String? title;
    String? body;
    if (stage == 'accepted') {
      title = 'Order Accepted';
      body = '${token.orgName} • Token $code has been accepted.';
    } else if (stage == 'preparing') {
      title = 'Order is Preparing';
      body = '${token.orgName} • Token $code is being prepared.';
    } else if (stage == 'ready') {
      title = 'Order is ready!';
      body = '${token.orgName} • Token $code is ready for pickup.';
    }
    if (title != null && body != null) {
      await _sendNotification(
        notifId: '${token.id}_$stage',
        uid: token.uid,
        orgId: token.orgId,
        tokenId: token.id,
        title: title,
        body: body,
        type: stage,
      );
    }
  }

  // Marks the current token done or skipped without calling the next one
  Future<void> finishCurrent(String queueId, String result) async {
    final queueRef = _db.doc('queues/$queueId');
    TokenModel? finishedToken;

    await _db.runTransaction((tx) async {
      final snap = await tx.get(queueRef);
      final data = snap.data();
      if (data == null) throw 'No tokens today';
      final currentId = data['current'] as String?;
      if (currentId == null) throw 'No current token to finish';

      final currentRef = _db.doc('tokens/$currentId');
      final currentSnap = await tx.get(currentRef);
      if (currentSnap.data() != null) {
        finishedToken = TokenModel.fromMap(currentSnap.id, currentSnap.data()!);
      }

      num avg = (data['avg'] ?? 10) as num;
      final calledAt = data['calledAt'] as Timestamp?;
      if (result == 'done' && calledAt != null) {
        final mins =
            DateTime.now().difference(calledAt.toDate()).inSeconds / 60;
        avg = avg * 0.7 + mins.clamp(1, 60) * 0.3;
      }

      tx.update(currentRef, {
        'status': result,
        if (result == 'done' && finishedToken?.isCafeOrder == true)
          'orderStage': 'ready',
      });
      tx.update(queueRef, {
        'current': null,
        'serving': 0,
        'avg': avg,
      });
    });

    if (finishedToken != null && result == 'done') {
      final code =
          formatTokenCode(finishedToken!.number, label: finishedToken!.orgName);
      await _sendNotification(
        notifId: '${finishedToken!.id}_done',
        uid: finishedToken!.uid,
        orgId: finishedToken!.orgId,
        tokenId: finishedToken!.id,
        title: 'Token $code completed',
        body: '${finishedToken!.orgName} • Thank you for visiting!',
        type: 'completed',
      );
    }
  }

  // Completes/skips current token (if any) and calls the next waiting token
  Future<void> callNext(String orgId, String queueId, String result) async {
    final tokensSnap = await _db
        .collection('tokens')
        .where('orgId', isEqualTo: orgId)
        .where('queueId', isEqualTo: queueId)
        .get();
    final queueRef = _db.doc('queues/$queueId');

    TokenModel? finishedToken;
    TokenModel? nextToken;
    final nearTokens = <TokenModel>[];

    await _db.runTransaction((tx) async {
      final snap = await tx.get(queueRef);
      final data = snap.data();
      if (data == null) throw 'No tokens today';
      if (data['paused'] == true) throw 'Resume the queue first';

      final state = QueueState.fromMap(queueId, data);
      final waitingList = state.orderedWaiting;
      num avg = state.avg;

      if (state.current != null) {
        final prevMatches =
            tokensSnap.docs.where((t) => t.id == state.current);
        if (prevMatches.isNotEmpty) {
          finishedToken =
              TokenModel.fromMap(prevMatches.first.id, prevMatches.first.data());
        }
        tx.update(_db.doc('tokens/${state.current}'), {
          'status': result,
          if (result == 'done' && finishedToken?.isCafeOrder == true)
            'orderStage': 'ready',
        });
        if (result == 'done' && state.calledAt != null) {
          final mins =
              DateTime.now().difference(state.calledAt!.toDate()).inSeconds / 60;
          avg = avg * 0.7 + mins.clamp(1, 60) * 0.3;
        }
      }

      String? nextCurrent;
      int nextServing = 0;
      if (waitingList.isNotEmpty) {
        final nextNum = waitingList.first;
        final matches = tokensSnap.docs.where(
          (t) => '${t['number']}' == nextNum && t['status'] == 'waiting',
        );
        if (matches.isEmpty) throw 'Next token document not found';
        final nextDoc = matches.first;
        nextToken = TokenModel.fromMap(nextDoc.id, nextDoc.data());
        nextCurrent = nextDoc.id;
        nextServing = int.parse(nextNum);

        tx.update(nextDoc.reference, {
          'status': 'serving',
          if (nextToken!.isCafeOrder && nextToken!.effectiveStage == 'generated')
            'orderStage': 'accepted',
        });

        // Next 2 waiting tokens after the called one get a "turn is near" alert
        for (final numStr in waitingList.skip(1).take(2)) {
          final nearMatch = tokensSnap.docs.where(
            (t) => '${t['number']}' == numStr && t['status'] == 'waiting',
          );
          if (nearMatch.isNotEmpty) {
            nearTokens.add(
              TokenModel.fromMap(nearMatch.first.id, nearMatch.first.data()),
            );
          }
        }
      }

      tx.update(queueRef, {
        'current': nextCurrent,
        'avg': avg,
        'calledAt': FieldValue.serverTimestamp(),
        'serving': nextServing,
        if (waitingList.isNotEmpty)
          'waiting.${waitingList.first}': FieldValue.delete(),
      });
    });

    // Send in-app notifications after the transaction commits
    if (finishedToken != null && result == 'done') {
      final code =
          formatTokenCode(finishedToken!.number, label: finishedToken!.orgName);
      await _sendNotification(
        notifId: '${finishedToken!.id}_done',
        uid: finishedToken!.uid,
        orgId: finishedToken!.orgId,
        tokenId: finishedToken!.id,
        title: 'Token $code completed',
        body: '${finishedToken!.orgName} • Thank you for visiting!',
        type: 'completed',
      );
    }
    if (nextToken != null) {
      final code =
          formatTokenCode(nextToken!.number, label: nextToken!.orgName);
      await _sendNotification(
        notifId: '${nextToken!.id}_serving',
        uid: nextToken!.uid,
        orgId: nextToken!.orgId,
        tokenId: nextToken!.id,
        title: nextToken!.isCafeOrder ? 'Order Accepted' : 'It\'s your turn!',
        body: nextToken!.isCafeOrder
            ? '${nextToken!.orgName} • Token $code is now being handled.'
            : '${nextToken!.orgName} • Please go to the counter for $code.',
        type: nextToken!.isCafeOrder ? 'accepted' : 'turn_near',
      );
    }
    for (final nt in nearTokens) {
      final code = formatTokenCode(nt.number, label: nt.orgName);
      await _sendNotification(
        notifId: '${nt.id}_near',
        uid: nt.uid,
        orgId: nt.orgId,
        tokenId: nt.id,
        title: 'Your turn is near!',
        body: '${nt.orgName} • Token $code is coming up soon.',
        type: 'turn_near',
      );
    }
  }
}
