import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/org.dart';
import '../providers/auth_provider.dart';
import '../providers/org_provider.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import 'menu_screen.dart';

class ServicesScreen extends ConsumerWidget {
  final Org org;
  const ServicesScreen(this.org, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(servicesProvider(org.id));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(org.name),
      ),
      body: servicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (services) => Page(
          children: [
            Banner2(
              org.name,
              org.branch,
              icon: categories[org.category] ?? Icons.apartment_rounded,
            ),
            const Text(
              'Choose a service',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (services.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No services added yet.'),
                ),
              ),
            for (final s in services)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const IconBadge(
                        icon: Icons.confirmation_number_rounded,
                        size: 46,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Daily limit: ${s.limit}',
                              style: const TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(100, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: () => org.isCafe
                            ? openScreen(context, MenuScreen(org, s))
                            : runAction(context, () async {
                                await ref
                                    .read(firestoreServiceProvider)
                                    .bookToken(
                                      orgId: org.id,
                                      orgName: org.name,
                                      service: s,
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Token booked! Open My Tokens to track it.',
                                      ),
                                    ),
                                  );
                                  Navigator.popUntil(
                                      context, (r) => r.isFirst);
                                }
                              }),
                        child: Text(org.isCafe ? 'Menu' : 'Get Token'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
