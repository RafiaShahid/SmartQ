import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme.dart';

// Counts down estimated wait using a Firestore timestamp (refresh never resets it)
class Countdown extends StatelessWidget {
  final int ahead;
  final num avg;
  final Timestamp? startedAt;
  const Countdown(this.ahead, this.avg, this.startedAt, {super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: Stream.periodic(const Duration(seconds: 1)),
        builder: (_, _) {
          final total = (ahead * avg * 60).round();
          if (startedAt == null) {
            return const Text(
              'Timer starts once your token is timestamped',
              style: TextStyle(color: muted, fontSize: 12),
            );
          }
          var left =
              total - DateTime.now().difference(startedAt!.toDate()).inSeconds;
          if (left < 0) left = 0;
          final mm = (left ~/ 60).toString().padLeft(2, '0');
          final ss = (left % 60).toString().padLeft(2, '0');
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: softPink,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined, color: coral, size: 20),
                const SizedBox(width: 8),
                Text(
                  '$mm:$ss',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  left == 0 ? 'Any moment' : 'remaining',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          );
        },
      );
}
