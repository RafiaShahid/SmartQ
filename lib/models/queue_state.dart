import 'package:cloud_firestore/cloud_firestore.dart';

// Represents a daily queue document in /queues/{queueId}
class QueueState {
  final String id;
  final String orgId;
  final String serviceId;
  final int last;
  final int serving;
  final bool paused;
  final String? current;
  final num avg;
  final Timestamp? calledAt;
  final Map<String, bool> waiting; // token number string -> isPriority

  const QueueState({
    required this.id,
    required this.orgId,
    required this.serviceId,
    required this.last,
    required this.serving,
    required this.paused,
    required this.current,
    required this.avg,
    required this.calledAt,
    required this.waiting,
  });

  factory QueueState.fromMap(String id, Map<String, dynamic> data) {
    final rawWaiting = Map<String, dynamic>.from(data['waiting'] ?? {});
    return QueueState(
      id: id,
      orgId: (data['orgId'] ?? '') as String,
      serviceId: (data['serviceId'] ?? '') as String,
      last: ((data['last'] ?? 0) as num).toInt(),
      serving: ((data['serving'] ?? 0) as num).toInt(),
      paused: (data['paused'] ?? false) as bool,
      current: data['current'] as String?,
      avg: (data['avg'] ?? 10) as num,
      calledAt: data['calledAt'] as Timestamp?,
      waiting: rawWaiting.map((k, v) => MapEntry(k, v == true)),
    );
  }

  // Waiting token numbers ordered: priority first, then smallest number
  List<String> get orderedWaiting {
    final keys = waiting.keys.toList();
    keys.sort((a, b) {
      final pa = waiting[a] == true;
      final pb = waiting[b] == true;
      if (pa != pb) return pa ? -1 : 1;
      return int.parse(a).compareTo(int.parse(b));
    });
    return keys;
  }
}
