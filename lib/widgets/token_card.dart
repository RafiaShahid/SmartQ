import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/token_model.dart';
import '../providers/auth_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../screens/track_token_screen.dart';
import 'app_layout.dart';

// Token summary card styled after the mockup's My Tokens screen
class TokenCard extends ConsumerWidget {
  final TokenModel token;
  const TokenCard(this.token, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = token.isLive(todayDate());
    final queue = live ? ref.watch(queueProvider(token.queueId)).asData?.value : null;

    int ahead = 0;
    int estMins = 0;
    if (queue != null && token.status == 'waiting') {
      final i = queue.orderedWaiting.indexOf('${token.number}');
      ahead = i < 0 ? 0 : i + (queue.serving != 0 ? 1 : 0);
      estMins = (ahead * queue.avg).round();
    }

    final code = formatTokenCode(token.number, label: token.orgName);
    final isFood = token.isCafeOrder;
    final stage = token.effectiveStage;
    final badgeText = isFood && live && stage == 'ready'
        ? 'Ready!'
        : isFood && live && stage == 'preparing'
            ? 'Preparing'
            : token.status == 'serving'
                ? 'Now Serving'
                : live
                    ? 'Live'
                    : token.status == 'done'
                        ? 'Done'
                        : token.status == 'cancelled'
                            ? 'Cancelled'
                            : token.status == 'skipped'
                                ? 'Skipped'
                                : 'Upcoming';
    final badgeColor = (isFood && live && stage == 'ready') ||
            token.status == 'serving' ||
            live
        ? (isFood && stage == 'preparing' ? starAmber : liveGreen)
        : token.status == 'cancelled' || token.status == 'skipped'
            ? coralDark
            : muted;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => openScreen(context, TrackTokenScreen(token.id, initial: token)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(
                icon: isFood
                    ? Icons.local_cafe_rounded
                    : Icons.confirmation_number_rounded,
                size: 54,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            token.orgName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        StatusBadge(badgeText, color: badgeColor),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      code,
                      style: const TextStyle(
                        color: coral,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      live && token.status == 'waiting'
                          ? (queue == null
                              ? 'Checking wait time...'
                              : 'Est. Wait: $estMins min • $ahead ahead')
                          : '${token.service} • ${token.date}',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: softPink,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View Details',
                              style: TextStyle(
                                color: coralDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: coralDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Helper to expose queue cancellation inside widgets if needed
Future<void> cancelTokenAction(
  BuildContext context,
  WidgetRef ref,
  TokenModel token,
) =>
    runAction(
      context,
      () => ref.read(firestoreServiceProvider).cancelToken(token),
    );
