import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/org.dart';
import '../providers/org_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import 'menu_screen.dart';
import 'services_screen.dart';

// Organization list screen with estimated wait and selectable cards like mockup
class OrgListScreen extends ConsumerStatefulWidget {
  final String category;
  const OrgListScreen(this.category, {super.key});

  @override
  ConsumerState<OrgListScreen> createState() => _OrgListScreenState();
}

class _OrgListScreenState extends ConsumerState<OrgListScreen> {
  Org? selected;

  @override
  Widget build(BuildContext context) {
    final orgsAsync = ref.watch(orgsByCategoryProvider(widget.category));
    final catIcon = categories[widget.category] ?? Icons.apartment_rounded;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(categoryLabel(widget.category)),
      ),
      body: orgsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orgs) {
          final current = selected != null && orgs.any((o) => o.id == selected!.id)
              ? selected
              : (orgs.isNotEmpty ? orgs.first : null);

          return Column(
            children: [
              Expanded(
                child: Page(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                  children: [
                    Banner2(
                      categoryLabel(widget.category),
                      'Pick a location and skip the line',
                      icon: catIcon,
                    ),
                    Text(
                      'Select ${categoryLabel(widget.category)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (orgs.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No organizations here yet.'),
                        ),
                      ),
                    for (final o in orgs)
                      _OrgSelectTile(
                        org: o,
                        icon: catIcon,
                        isSelected: current?.id == o.id,
                        onTap: () => setState(() => selected = o),
                      ),
                  ],
                ),
              ),
              if (current != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _openOrg(current),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Continue'),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _openOrg(Org org) {
    if (org.isCafe) {
      final services = ref.read(servicesProvider(org.id)).asData?.value ?? [];
      if (services.isNotEmpty) {
        openScreen(context, MenuScreen(org, services.first));
        return;
      }
    }
    openScreen(context, ServicesScreen(org));
  }
}

class _OrgSelectTile extends ConsumerWidget {
  final Org org;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _OrgSelectTile({
    required this.org,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(servicesProvider(org.id)).asData?.value ?? [];
    int estWait = 0;
    if (services.isNotEmpty) {
      final qid = buildQueueId(org.id, services.first.id);
      final q = ref.watch(queueProvider(qid)).asData?.value;
      if (q != null) {
        estWait = (q.orderedWaiting.length * q.avg).round();
      }
    }

    return Card(
      color: isSelected ? const Color(0xFFFDEEEE) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? coral : cardBorder,
          width: isSelected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconBadge(icon: icon, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      org.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      org.branch,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded,
                            size: 14, color: muted),
                        const SizedBox(width: 4),
                        Text(
                          estWait == 0 ? 'No wait' : '$estWait min wait',
                          style: const TextStyle(
                            color: muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? coral : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? coral : cardBorder,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        size: 15, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
