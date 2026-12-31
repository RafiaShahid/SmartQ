import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).asData?.value;
    final tokens = ref.watch(myTokensProvider).asData?.value ?? [];
    final activeCount = tokens.where((t) => t.isLive(todayDate())).length;

    final email = user?.email ?? '';
    final name = _nameFromEmail(email);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Page(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: softPink,
                    child: Text(
                      name.isEmpty ? 'U' : name[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: coral,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(email, style: const TextStyle(color: muted, fontSize: 13)),
                  const SizedBox(height: 10),
                  StatusBadge(
                    (user?.role ?? 'customer').toUpperCase(),
                    color: coral,
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          '$activeCount',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: coral,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text('Active Tokens',
                            style: TextStyle(color: muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          '${tokens.length}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text('Total Tokens',
                            style: TextStyle(color: muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: coral),
                  title: const Text('SmartQ'),
                  subtitle: const Text('Multi-organization token & queue system'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => ref.read(authServiceProvider).signOut(),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Logout'),
            ),
          ),
        ],
      ),
    );
  }
}

String _nameFromEmail(String email) {
  final part = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim();
  if (part.isEmpty) return 'Guest';
  return part[0].toUpperCase() + part.substring(1);
}
