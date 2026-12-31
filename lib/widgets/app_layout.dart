import 'package:flutter/material.dart';
import '../theme.dart';

const categories = {
  'Cafés': Icons.local_cafe_rounded,
  'Hospitals': Icons.local_hospital_rounded,
  'Banks': Icons.account_balance_rounded,
  'Universities': Icons.school_rounded,
  'Salons': Icons.content_cut_rounded,
  'Other services': Icons.grid_view_rounded,
};

// Display label matching mockup ("More" maps to Firestore 'Other services')
String categoryLabel(String key) => key == 'Other services' ? 'More' : key;

void openScreen(BuildContext context, Widget screen) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

// Runs an async action and shows errors in a SnackBar
Future<void> runAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: coralDark,
        ),
      );
    }
  }
}

class Page extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;
  const Page({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) => ListView(
        padding: padding,
        children: children,
      );
}

class Banner2 extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  const Banner2(
    this.title,
    this.subtitle, {
    super.key,
    this.icon = Icons.confirmation_number_rounded,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: headerGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2EE8636B),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xE6FFFFFF),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
          ],
        ),
      );
}

class NumberPanel extends StatelessWidget {
  final String label;
  final String number;
  const NumberPanel(this.label, this.number, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        decoration: BoxDecoration(
          color: softPink,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              number,
              style: const TextStyle(
                color: coral,
                fontSize: 48,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      );
}

// Small rounded status pill (Live, Upcoming, Done, etc.)
class StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  const StatusBadge(this.text, {super.key, this.color = liveGreen});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

// Soft pink rounded icon circle used across cards and headers
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double size;
  const IconBadge({
    super.key,
    required this.icon,
    this.color = coral,
    this.bgColor = softPink,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Icon(icon, color: color, size: size * 0.52),
      );
}
