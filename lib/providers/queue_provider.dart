import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notification_model.dart';
import '../models/queue_state.dart';
import '../models/token_model.dart';
import 'auth_provider.dart';

// StreamProvider for a single daily queue
final queueProvider =
    StreamProvider.family<QueueState?, String>((ref, queueId) {
  return ref.watch(firestoreServiceProvider).watchQueue(queueId);
});

// StreamProvider for the current customer's tokens
final myTokensProvider = StreamProvider<List<TokenModel>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).watchMyTokens(user.uid);
});

// StreamProvider for all tokens of an organization
final orgTokensProvider =
    StreamProvider.family<List<TokenModel>, String>((ref, orgId) {
  return ref.watch(firestoreServiceProvider).watchOrgTokens(orgId);
});

// StreamProvider for all tokens of one queue inside an organization
final queueTokensProvider = StreamProvider.family<List<TokenModel>,
    ({String orgId, String queueId})>((ref, args) {
  return ref
      .watch(firestoreServiceProvider)
      .watchQueueTokens(args.orgId, args.queueId);
});

// StreamProvider for the current user's stored in-app notifications
final myNotificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).watchMyNotifications(user.uid);
});
