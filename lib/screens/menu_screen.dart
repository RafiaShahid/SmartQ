import 'dart:convert';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/menu_item.dart';
import '../models/org.dart';
import '../models/service_item.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/org_provider.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';

// Café menu screen matching the mockup (Food/Drinks/Snacks tabs + cart bar)
class MenuScreen extends ConsumerStatefulWidget {
  final Org org;
  final ServiceItem service;
  const MenuScreen(this.org, this.service, {super.key});

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  String selectedTab = 'Food';

  @override
  Widget build(BuildContext context) {
    final menuAsync =
        ref.watch(menuProvider((orgId: widget.org.id, availableOnly: true)));
    final cart = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(widget.org.name),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.shopping_cart_outlined, color: ink),
                if (cart.values.fold<int>(0, (a, b) => a + b) > 0)
                  Positioned(
                    right: 0,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: coral,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${cart.values.fold<int>(0, (a, b) => a + b)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: menuAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          final visible =
              items.where((m) => m.category == selectedTab).toList();
          final chosen = items.where((m) => (cart[m.id] ?? 0) > 0).toList();
          var total = 0;
          for (final m in chosen) {
            total += cart[m.id]! * m.price;
          }

          return Column(
            children: [
              // Food / Drinks / Snacks pill tabs
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                child: Row(
                  children: [
                    for (final cat in menuCategories)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: GestureDetector(
                            onTap: () => setState(() => selectedTab = cat),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: selectedTab == cat ? coral : softPink,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                cat,
                                style: TextStyle(
                                  color: selectedTab == cat ? Colors.white : ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Menu items list
              Expanded(
                child: Page(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                  children: [
                    if (visible.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            items.isEmpty
                                ? 'No menu items available yet.'
                                : 'No $selectedTab items yet.',
                            style: const TextStyle(color: muted),
                          ),
                        ),
                      ),
                    for (final m in visible)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: m.photo.isEmpty
                                    ? const IconBadge(
                                        icon: Icons.fastfood_rounded,
                                        size: 62,
                                      )
                                    : Image.memory(
                                        base64Decode(m.photo),
                                        width: 62,
                                        height: 62,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Rs. ${m.price}',
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _QtyControl(
                                qty: cart[m.id] ?? 0,
                                onMinus: (cart[m.id] ?? 0) == 0
                                    ? null
                                    : () => cartNotifier.decrement(m.id),
                                onPlus: () => cartNotifier.increment(m.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Bottom total & Place Order bar
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: cardBorder)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome_rounded,
                            color: coral, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Total: Rs. $total',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: total == 0
                            ? null
                            : () => runAction(context, () async {
                                  await ref
                                      .read(firestoreServiceProvider)
                                      .bookToken(
                                    orgId: widget.org.id,
                                    orgName: widget.org.name,
                                    service: widget.service,
                                    isCafe: true,
                                    extra: {
                                      'items': chosen
                                          .map((m) => '${cart[m.id]} x ${m.name}')
                                          .join(', '),
                                      'total': total,
                                    },
                                  );
                                  cartNotifier.clear();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Order placed! Track it in My Tokens.',
                                        ),
                                      ),
                                    );
                                    Navigator.popUntil(
                                        context, (r) => r.isFirst);
                                  }
                                }),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Place Order'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QtyControl extends StatelessWidget {
  final int qty;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;
  const _QtyControl({
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CircleBtn(icon: Icons.remove_rounded, filled: false, onTap: onMinus),
          SizedBox(
            width: 26,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
          _CircleBtn(icon: Icons.add_rounded, filled: true, onTap: onPlus),
        ],
      );
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final VoidCallback? onTap;
  const _CircleBtn({required this.icon, required this.filled, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: filled
                ? coral
                : (onTap == null ? const Color(0xFFF3E2E4) : softPink),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 16,
            color: filled ? Colors.white : (onTap == null ? muted : coral),
          ),
        ),
      );
}
