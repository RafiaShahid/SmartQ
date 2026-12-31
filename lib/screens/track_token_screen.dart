import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/token_model.dart';
import '../providers/auth_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import '../widgets/countdown.dart';

// Full Track Token screen with live Firestore countdown, stages, and QR code
class TrackTokenScreen extends ConsumerWidget {
  final String tokenId;
  final TokenModel? initial;
  const TrackTokenScreen(this.tokenId, {super.key, this.initial});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokensAsync = ref.watch(myTokensProvider);
    final tokens = tokensAsync.asData?.value ?? [];
    final matched = tokens.where((t) => t.id == tokenId);
    final token = matched.isNotEmpty ? matched.first : initial;

    if (token == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Track Token')),
        body: const Center(child: Text('Token not found.')),
      );
    }

    final live = token.isLive(todayDate());
    final queueAsync = ref.watch(queueProvider(token.queueId));
    final q = queueAsync.asData?.value;

    final isCafe = token.isCafeOrder;
    final code = formatTokenCode(token.number, label: token.orgName);
    final nowServingCode = q == null || q.serving == 0
        ? '--'
        : formatTokenCode(q.serving, label: token.orgName);

    int ahead = 0;
    if (q != null && token.status == 'waiting') {
      final idx = q.orderedWaiting.indexOf('${token.number}');
      ahead = idx < 0 ? 0 : idx + (q.serving != 0 ? 1 : 0);
    }
    final estMins = q == null ? 0 : (ahead * q.avg).round();
    final totalPositions = (q?.last ?? token.number).clamp(1, 999);
    final progress = token.status == 'serving' || token.status == 'done'
        ? 1.0
        : (1 - (ahead / totalPositions)).clamp(0.08, 0.96);
    final pct = (progress * 100).round();

    // Use queue's last call time, or fall back to token booking time (both server timestamps)
    final countdownStart = q?.calledAt ?? token.createdAt;
    final stageIdx = cafeStages.indexOf(token.effectiveStage);
    final isReady = isCafe && token.effectiveStage == 'ready';

    final badgeText = isReady && live
        ? 'Ready!'
        : live
            ? 'Live'
            : token.status == 'done'
                ? 'Completed'
                : token.status.toUpperCase();
    final badgeColor = isReady || live
        ? liveGreen
        : token.status == 'done'
            ? infoBlue
            : muted;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Track Token'),
      ),
      body: Page(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
        children: [
          // Organization header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  IconBadge(
                    icon: isCafe
                        ? Icons.local_cafe_rounded
                        : Icons.confirmation_number_rounded,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          token.orgName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          token.service,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(badgeText, color: badgeColor),
                ],
              ),
            ),
          ),

          // Big token number card
          NumberPanel('Your Token Number', code),

          // Now Serving + Estimated Wait mini cards
          if (live) ...[
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Now Serving',
                    value: nowServingCode,
                    icon: Icons.people_outline_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: 'Estimated Wait',
                    value: isReady
                        ? 'Ready!'
                        : token.status == 'serving'
                            ? 'Your turn!'
                            : '$estMins min',
                    icon: Icons.schedule_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Progress bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isReady
                      ? 'Ready for pickup at counter'
                      : token.status == 'serving'
                          ? 'Please go to the counter'
                          : '$ahead Token${ahead == 1 ? '' : 's'} Ahead',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '$pct%',
                  style: const TextStyle(
                    color: coral,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: softPink,
                color: coral,
              ),
            ),
            if (q != null && token.status == 'waiting' && !isReady) ...[
              const SizedBox(height: 14),
              Center(child: Countdown(ahead, q.avg, countdownStart)),
            ],
            if (q?.paused == true) ...[
              const SizedBox(height: 10),
              const Center(
                child: StatusBadge('Queue is paused', color: starAmber),
              ),
            ],
          ],

          // Order summary for cafés
          if (token.items != null) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const IconBadge(icon: Icons.receipt_long_rounded, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            token.items!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'Total: Rs ${token.total ?? 0}',
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Stage checklist
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: isCafe
                    ? [
                        for (int i = 0; i < cafeStages.length; i++)
                          _StageRow(
                            stageLabel(cafeStages[i]),
                            token.status == 'done' || i < stageIdx || isReady,
                            token.status != 'done' && !isReady && i == stageIdx,
                          ),
                      ]
                    : [
                        _StageRow(
                          'Waiting',
                          token.status == 'serving' || token.status == 'done',
                          token.status == 'waiting',
                        ),
                        _StageRow(
                          'Serving',
                          token.status == 'done',
                          token.status == 'serving',
                        ),
                        _StageRow(
                          'Completed',
                          token.status == 'done',
                          false,
                        ),
                      ],
              ),
            ),
          ),

          // QR Code card
          if (live) ...[
            const SizedBox(height: 6),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Show QR at Counter',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 10),
                    QrImageView(
                      data: token.id,
                      size: 132,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: ink,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Bottom hint banner matching mockup
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isReady ? liveGreen.withValues(alpha: 0.14) : softPink,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isReady
                      ? Icons.check_circle_rounded
                      : Icons.notifications_active_rounded,
                  color: isReady ? liveGreen : coral,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  isReady
                      ? 'Your order is ready for pickup!'
                      : ahead <= 2 && live
                          ? 'Your turn is very near!'
                          : "You'll be notified soon",
                  style: TextStyle(
                    color: isReady ? liveGreen : coralDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          if (live && token.status == 'waiting' && !isReady) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => runAction(context, () async {
                await ref.read(firestoreServiceProvider).cancelToken(token);
                if (context.mounted) Navigator.pop(context);
              }),
              child: const Text('Cancel Token'),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: muted),
                const SizedBox(width: 4),
                Text(label,
                    style: const TextStyle(color: muted, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: ink,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

class _StageRow extends StatelessWidget {
  final String label;
  final bool completed;
  final bool active;
  const _StageRow(this.label, this.completed, this.active);

  @override
  Widget build(BuildContext context) {
    final color = completed
        ? liveGreen
        : active
            ? coral
            : cardBorder;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: completed ? liveGreen : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: active ? 4 : 2),
            ),
            child: completed
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontWeight: active || completed ? FontWeight.w700 : FontWeight.w500,
              color: active
                  ? coralDark
                  : completed
                      ? ink
                      : muted,
            ),
          ),
        ],
      ),
    );
  }
}
