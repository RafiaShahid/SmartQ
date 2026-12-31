import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/org.dart';
import '../models/service_item.dart';
import '../models/token_model.dart';
import '../providers/auth_provider.dart';
import '../providers/org_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import '../widgets/board.dart';
import 'menu_admin_screen.dart';
import 'queue_screen.dart';
import 'staff_requests_screen.dart';

// Staff & Admin dashboard matching the mockup (counts, current token, actions)
class ManageHome extends ConsumerWidget {
  final String orgId;
  final bool isAdmin;
  const ManageHome(this.orgId, {super.key, required this.isAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orgAsync = ref.watch(orgProvider(orgId));
    final servicesAsync = ref.watch(servicesProvider(orgId));
    final tokensAsync = ref.watch(orgTokensProvider(orgId));

    return orgAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error loading organization: $e'),
              TextButton(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                child: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
      data: (org) {
        if (org == null) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Organization not found.'),
                  TextButton(
                    onPressed: () => ref.read(authServiceProvider).signOut(),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          );
        }

        final todayTokens = (tokensAsync.asData?.value ?? [])
            .where((t) => t.date == todayDate())
            .toList();
        final services = servicesAsync.asData?.value ?? [];

        return Scaffold(
          appBar: AppBar(
            title: Text(isAdmin ? 'Admin Dashboard' : 'Staff Dashboard'),
            actions: [
              IconButton(
                tooltip: 'Logout',
                onPressed: () => ref.read(authServiceProvider).signOut(),
                icon: const Icon(Icons.logout_rounded, color: coralDark),
              ),
            ],
          ),
          body: servicesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (_) => Page(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              children: [
                // Organization overview card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        IconBadge(
                          icon: categories[org.category] ??
                              Icons.storefront_rounded,
                          size: 48,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                org.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Queue Overview • ${org.branch}',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (services.isNotEmpty)
                          IconButton(
                            tooltip: 'Display Board',
                            icon: const Icon(Icons.tv_rounded, color: coral),
                            onPressed: () => openScreen(
                              context,
                              Board(
                                buildQueueId(org.id, services.first.id),
                                org.name,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Inline queue controls for the primary service (or café)
                if (services.isNotEmpty)
                  _QuickQueuePanel(
                    org: org,
                    service: services.first,
                    todayTokens: todayTokens
                        .where((t) =>
                            t.queueId == buildQueueId(org.id, services.first.id))
                        .toList(),
                  ),

                // Admin management actions
                if (isAdmin) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Admin Tools',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: () => org.isCafe
                              ? openScreen(context, MenuAdminScreen(org.id))
                              : showDialog(
                                  context: context,
                                  builder: (_) => _ServiceForm(org.id),
                                ),
                          icon: Icon(
                            org.isCafe
                                ? Icons.restaurant_menu_rounded
                                : Icons.add_rounded,
                            size: 18,
                          ),
                          label: Text(org.isCafe ? 'Menu' : 'Add Service'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: () =>
                              openScreen(context, StaffRequestsScreen(org.id)),
                          icon: const Icon(Icons.group_rounded, size: 18),
                          label: const Text('Staff'),
                        ),
                      ),
                    ],
                  ),
                ],

                // All services list (great when non-café has multiple services)
                if (services.length > 1 || (services.isNotEmpty && !org.isCafe)) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Services & Queues',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  for (final s in services)
                    Card(
                      child: ListTile(
                        leading: const IconBadge(
                          icon: Icons.queue_rounded,
                          size: 44,
                        ),
                        title: Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Limit: ${s.limit} / day',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                        onTap: () => openScreen(
                          context,
                          QueueScreen(org, s),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isAdmin && !org.isCafe)
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: coralDark),
                                onPressed: () => runAction(
                                  context,
                                  () => ref
                                      .read(firestoreServiceProvider)
                                      .deleteService(org.id, s.id),
                                ),
                              ),
                            const Icon(Icons.chevron_right_rounded,
                                color: muted),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickQueuePanel extends ConsumerWidget {
  final Org org;
  final ServiceItem service;
  final List<TokenModel> todayTokens;

  const _QuickQueuePanel({
    required this.org,
    required this.service,
    required this.todayTokens,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qid = buildQueueId(org.id, service.id);
    final q = ref.watch(queueProvider(qid)).asData?.value;
    final fs = ref.read(firestoreServiceProvider);
    final paused = q?.paused == true;

    final pendingCount = org.isCafe
        ? todayTokens
            .where((t) =>
                (t.status == 'waiting' || t.status == 'serving') &&
                (t.effectiveStage == 'generated' ||
                    t.effectiveStage == 'accepted'))
            .length
        : todayTokens.where((t) => t.status == 'waiting').length;
    final preparingCount = org.isCafe
        ? todayTokens
            .where((t) =>
                (t.status == 'waiting' || t.status == 'serving') &&
                t.effectiveStage == 'preparing')
            .length
        : todayTokens.where((t) => t.status == 'serving').length;
    final readyCount = org.isCafe
        ? todayTokens
            .where((t) =>
                t.status != 'cancelled' &&
                t.status != 'skipped' &&
                t.effectiveStage == 'ready')
            .length
        : todayTokens.where((t) => t.status == 'done').length;

    final currentCode = q == null || q.serving == 0
        ? '--'
        : formatTokenCode(q.serving, label: org.name);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        // 3 count tiles like the mockup
        Row(
          children: [
            Expanded(
              child: _CountCard(
                count: pendingCount,
                label: org.isCafe ? 'Pending' : 'Waiting',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CountCard(
                count: preparingCount,
                label: org.isCafe ? 'Preparing' : 'Serving',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CountCard(
                count: readyCount,
                label: org.isCafe ? 'Ready' : 'Done',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Big Call Next Token button
        FilledButton(
          onPressed: () =>
              runAction(context, () => fs.callNext(org.id, qid, 'done')),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Call Next Token'),
              SizedBox(width: 8),
              Icon(Icons.play_arrow_rounded, size: 22),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Current Token card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: softPink,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Current Token',
                          style: TextStyle(
                            color: muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (paused)
                          const StatusBadge('Paused', color: starAmber),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentCode,
                      style: const TextStyle(
                        color: coral,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => openScreen(context, QueueScreen(org, service)),
                icon: const Icon(Icons.list_alt_rounded, size: 18),
                label: const Text('All'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Skip, Complete, Pause quick action tiles matching mockup
        Row(
          children: [
            Expanded(
              child: _ActionTile(
                icon: Icons.skip_next_rounded,
                label: 'Skip',
                onTap: () =>
                    runAction(context, () => fs.callNext(org.id, qid, 'skipped')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionTile(
                icon: Icons.check_circle_rounded,
                label: 'Complete',
                onTap: q?.current == null
                    ? null
                    : () => runAction(
                        context, () => fs.finishCurrent(qid, 'done')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionTile(
                icon: paused ? Icons.play_circle_rounded : Icons.pause_rounded,
                label: paused ? 'Resume' : 'Pause',
                onTap: q == null
                    ? null
                    : () => runAction(
                        context, () => fs.setQueuePaused(qid, !paused)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  final int count;
  final String label;
  const _CountCard({required this.count, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: const TextStyle(
                color: ink,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      );
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _ActionTile({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: onTap == null ? const Color(0xFFF3E4E6) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              children: [
                Icon(icon, color: onTap == null ? muted : coral, size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: onTap == null ? muted : ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _ServiceForm extends ConsumerStatefulWidget {
  final String orgId;
  const _ServiceForm(this.orgId);

  @override
  ConsumerState<_ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends ConsumerState<_ServiceForm> {
  final name = TextEditingController();
  final limit = TextEditingController(text: '50');

  @override
  void dispose() {
    name.dispose();
    limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Add service'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Service name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: limit,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily limit'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 42)),
            onPressed: () => runAction(context, () async {
              final n = name.text.trim();
              final l = int.tryParse(limit.text);
              if (n.isEmpty || l == null || l <= 0) {
                throw 'Enter a valid name and daily limit';
              }
              await ref
                  .read(firestoreServiceProvider)
                  .addService(widget.orgId, n, l);
              if (context.mounted) Navigator.pop(context);
            }),
            child: const Text('Save'),
          ),
        ],
      );
}
