import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/queue_provider.dart';
import '../theme.dart';

// Full-screen token display board for a counter TV
class Board extends ConsumerWidget {
  final String queueId;
  final String title;
  const Board(this.queueId, this.title, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueAsync = ref.watch(queueProvider(queueId));
    return Scaffold(
      backgroundColor: ink,
      appBar: AppBar(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: queueAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('$e', style: const TextStyle(color: Colors.white)),
        ),
        data: (q) {
          final next = q?.orderedWaiting.take(4).toList() ?? [];
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'NOW SERVING',
                      style: TextStyle(color: softPink, fontSize: 30),
                    ),
                    Text(
                      formatTokenCode(q?.serving ?? 0, label: title),
                      style: const TextStyle(
                        color: coral,
                        fontSize: 120,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      next.isEmpty
                          ? 'No one waiting'
                          : 'Next:  ${next.join('   ')}',
                      style: const TextStyle(color: Colors.white, fontSize: 28),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
