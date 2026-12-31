import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/org_provider.dart';
import '../providers/queue_provider.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import '../widgets/token_card.dart';
import 'notifications_screen.dart';
import 'org_list_screen.dart';
import 'profile_screen.dart';
import 'services_screen.dart';

class CustomerHome extends ConsumerStatefulWidget {
  const CustomerHome({super.key});

  @override
  ConsumerState<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends ConsumerState<CustomerHome> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(onOpenNotifications: () => setState(() => tab = 2)),
      const _MyTokensTab(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];

    final unread = (ref.watch(myNotificationsProvider).asData?.value ?? [])
        .where((n) => !n.read)
        .length;

    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: cardBorder)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(Icons.confirmation_number_rounded),
              label: 'My Tokens',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: unread > 0,
                backgroundColor: coral,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: unread > 0,
                backgroundColor: coral,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_rounded),
              ),
              label: 'Notifications',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeTab extends ConsumerStatefulWidget {
  final VoidCallback onOpenNotifications;
  const _HomeTab({required this.onOpenNotifications});

  @override
  ConsumerState<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<_HomeTab> {
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).asData?.value;
    final orgs = ref.watch(orgsProvider).asData?.value ?? [];
    final rawName = (user?.email ?? '').split('@').first;
    final greetingName = rawName.isEmpty
        ? 'there'
        : rawName[0].toUpperCase() + rawName.substring(1);

    final query = search.text.trim().toLowerCase();
    final matchedOrgs = query.isEmpty
        ? []
        : orgs
            .where((o) =>
                o.name.toLowerCase().contains(query) ||
                o.branch.toLowerCase().contains(query) ||
                o.category.toLowerCase().contains(query))
            .toList();
    final featuredCafe = orgs.where((o) => o.isCafe).firstOrNull;

    return SafeArea(
      child: Page(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        children: [
          // Top bar row
          Row(
            children: [
              const IconBadge(
                icon: Icons.confirmation_number_rounded,
                size: 40,
              ),
              const SizedBox(width: 10),
              const Text(
                'SmartQ',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: coralDark,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Notifications',
                onPressed: widget.onOpenNotifications,
                icon: Badge(
                  isLabelVisible:
                      (ref.watch(myNotificationsProvider).asData?.value ?? [])
                          .any((n) => !n.read),
                  backgroundColor: coral,
                  child:
                      const Icon(Icons.notifications_none_rounded, color: ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Hello, $greetingName!',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'What would you like to do today?',
            style: TextStyle(color: muted, fontSize: 14),
          ),
          const SizedBox(height: 16),

          // Search bar
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search for services...',
              prefixIcon: const Icon(Icons.search_rounded, color: muted),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, color: muted),
                      onPressed: () {
                        search.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // Live search results
          if (query.isNotEmpty) ...[
            if (matchedOrgs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No matching organizations found.',
                  style: TextStyle(color: muted),
                ),
              ),
            for (final o in matchedOrgs)
              Card(
                child: ListTile(
                  leading: IconBadge(
                    icon: categories[o.category] ?? Icons.apartment_rounded,
                    size: 44,
                  ),
                  title: Text(o.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${o.category} • ${o.branch}',
                      style: const TextStyle(color: muted, fontSize: 12)),
                  trailing:
                      const Icon(Icons.chevron_right_rounded, color: muted),
                  onTap: () => openScreen(context, ServicesScreen(o)),
                ),
              ),
            const SizedBox(height: 8),
          ],

          // Featured café card matching mockup
          if (query.isEmpty)
            Card(
              color: const Color(0xFFFDEEEE),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => featuredCafe != null
                    ? openScreen(context, ServicesScreen(featuredCafe))
                    : openScreen(context, const OrgListScreen('Cafés')),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const IconBadge(
                        icon: Icons.local_cafe_rounded,
                        size: 62,
                        color: Colors.white,
                        bgColor: coral,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              featuredCafe?.name ?? 'Explore Cafés',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Order now & pick up with ease!',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: coralDark),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 16),
          const Text(
            'Explore Categories',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.96,
            children: [
              for (final c in categories.entries)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => openScreen(context, OrgListScreen(c.key)),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cardBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12B84A52),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconBadge(icon: c.value, size: 46),
                        const SizedBox(height: 8),
                        Text(
                          categoryLabel(c.key),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MyTokensTab extends ConsumerStatefulWidget {
  const _MyTokensTab();

  @override
  ConsumerState<_MyTokensTab> createState() => _MyTokensTabState();
}

class _MyTokensTabState extends ConsumerState<_MyTokensTab> {
  bool showHistory = false;

  @override
  Widget build(BuildContext context) {
    final tokensAsync = ref.watch(myTokensProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Tokens')),
      body: tokensAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tokens) {
          final today = todayDate();
          final sorted = [...tokens]
            ..sort((a, b) => b.date.compareTo(a.date));
          final filtered = sorted
              .where((t) => showHistory ? !t.isLive(today) : t.isLive(today))
              .toList();

          return Page(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
            children: [
              // Active / History pill toggle
              Container(
                padding: const EdgeInsets.all(4),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: softPink,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _PillTab(
                        label: 'Active',
                        selected: !showHistory,
                        onTap: () => setState(() => showHistory = false),
                      ),
                    ),
                    Expanded(
                      child: _PillTab(
                        label: 'History',
                        selected: showHistory,
                        onTap: () => setState(() => showHistory = true),
                      ),
                    ),
                  ],
                ),
              ),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 50),
                  child: Column(
                    children: [
                      const IconBadge(
                        icon: Icons.confirmation_number_outlined,
                        size: 62,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        showHistory
                            ? 'No past tokens yet'
                            : 'No active tokens right now',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Book a token from Home to track it here.',
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              for (final t in filtered) TokenCard(t),
            ],
          );
        },
      ),
    );
  }
}

class _PillTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PillTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? coral : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}
