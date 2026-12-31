import 'package:flutter/material.dart';
import '../theme.dart';

// Centers the entire app inside a 430px mobile-shaped frame on Chrome/desktop
class MobileFrame extends StatelessWidget {
  final Widget child;
  const MobileFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: outerBg,
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 460;
            return Container(
              constraints: const BoxConstraints(maxWidth: 430),
              margin: isWide
                  ? const EdgeInsets.symmetric(vertical: 12)
                  : EdgeInsets.zero,
              decoration: isWide
                  ? BoxDecoration(
                      color: blushBg,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x269E3E47),
                          blurRadius: 28,
                          offset: Offset(0, 10),
                        ),
                      ],
                    )
                  : const BoxDecoration(color: blushBg),
              clipBehavior: Clip.antiAlias,
              child: child,
            );
          },
        ),
      ),
    );
  }
}
