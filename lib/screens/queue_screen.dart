import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/org.dart';
import '../models/service_item.dart';
import '../models/token_model.dart';
import '../providers/auth_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import '../widgets/board.dart';

// Queue management screen with café order stages, priority, check-in, and controls
class QueueScreen extends ConsumerWidget {
  final Org org;
  final ServiceItem service;
  const QueueScreen(this.org, this.service, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qid = buildQueueId(org.id, service.id);
    final queueAsync = ref.watch(queueProvider(qid));
    final tokensAsync =
        ref.watch(queueTokensProvider((orgId: org.id, queueId: qid)));
    final fs = ref.read(firestoreServiceProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(service.name),
        actions: [
          IconButton(
            tooltip: 'Display board',
            icon: const Icon(Icons.tv_rounded, color: coral),
            onPressed: () => openScreen(context, Board(qid, org.name)),
          ),
        ],
      ),
      body: queueAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (q) {
          if (q == null) {
            return const Center(child: Text('No tokens today.'));
          }
          final all = tokensAsync.asData?.value ?? <TokenModel>[];
          final servingCode = q.serving == 0
              ? '--'
              : formatTokenCode(q.serving, label: org.name);

          Widget row(TokenModel t) {
            final isPriority = q.waiting['${t.number}'] == true;
            final code = formatTokenCode(t.number, label: org.name);
            final stage = t.effectiveStage;
            final nextStage = _nextCafeStage(stage);

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          code,
                          style: const TextStyle(
                            color: coral,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          t.isCafeOrder ? stageLabel(stage) : t.status.toUpperCase(),
                          color: t.status == 'serving' || stage == 'ready'
                              ? liveGreen
                              : coralDark,
                        ),
                        if (isPriority) ...[
                          const SizedBox(width: 6),
                          const StatusBadge('PRIORITY', color: starAmber),
                        ],
                        const Spacer(),
                        IconButton(
                          tooltip: 'Check in',
                          icon: Icon(
                            Icons.how_to_reg_rounded,
                            color: t.checkedIn ? liveGreen : muted,
                          ),
                          onPressed: () =>
                              runAction(context, () => fs.checkInToken(t.id)),
                        ),
                        if (t.status == 'waiting')
                          IconButton(
                            tooltip: 'Priority',
                            icon: Icon(
                              Icons.priority_high_rounded,
                              color: isPriority ? starAmber : muted,
                            ),
                            onPressed: () => runAction(
                              context,
                              () => fs.togglePriority(qid, t.number, isPriority),
                            ),
                          ),
                      ],
                    ),
                    if (t.items != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${t.items} (Rs ${t.total ?? 0})',
                        style: const TextStyle(color: ink, fontSize: 13),
                      ),
                    ],
                    if (t.checkedIn)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Checked in at counter',
                          style: TextStyle(color: liveGreen, fontSize: 12),
                        ),
                      ),
                    // Café stage action button
                    if (t.isCafeOrder && nextStage != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            backgroundColor: nextStage == 'ready'
                                ? liveGreen
                                : coral,
                          ),
                          onPressed: () => runAction(
                            context,
                            () => fs.updateOrderStage(t, nextStage),
                          ),
                          child: Text(_nextCafeLabel(nextStage)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          return Page(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
            children: [
              NumberPanel('Now Serving', servingCode),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () =>
                    runAction(context, () => fs.callNext(org.id, qid, 'done')),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Call Next Token'),
                    SizedBox(width: 8),
                    Icon(Icons.play_arrow_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => runAction(
                          context, () => fs.callNext(org.id, qid, 'skipped')),
                      child: const Text('Skip'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: q.current == null
                          ? null
                          : () => runAction(
                              context, () => fs.finishCurrent(qid, 'done')),
                      child: const Text('Complete'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => runAction(
                          context, () => fs.setQueuePaused(qid, !q.paused)),
                      child: Text(q.paused ? 'Resume' : 'Pause'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Active Queue',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              for (final t in all.where((t) => t.status == 'serving')) row(t),
              for (final n in q.orderedWaiting)
                for (final t in all.where((t) => '${t.number}' == n)) row(t),
            ],
          );
        },
      ),
    );
  }
}

String? _nextCafeStage(String current) {
  switch (current) {
    case 'generated':
      return 'accepted';
    case 'accepted':
      return 'preparing';
    case 'preparing':
      return 'ready';
    default:
      return null;
  }
}

String _nextCafeLabel(String next) {
  switch (next) {
    case 'accepted':
      return 'Accept Order';
    case 'preparing':
      return 'Start Preparing';
    case 'ready':
      return 'Mark Ready for Pickup';
    default:
      return 'Update';
  }
}
