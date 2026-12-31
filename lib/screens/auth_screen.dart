import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';

class AuthScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  const AuthScreen({super.key, this.onBack});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  final org = TextEditingController();
  final branch = TextEditingController();

  bool signup = false;
  bool busy = false;
  String role = 'customer';
  String category = 'Cafés';

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    org.dispose();
    branch.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => busy = true);
    final authService = ref.read(authServiceProvider);
    await runAction(context, () async {
      if (!signup) {
        await authService.signIn(email.text, pass.text);
      } else {
        await authService.signUp(
          email: email.text,
          password: pass.text,
          role: role,
          orgName: org.text,
          branch: branch.text,
          category: category,
        );
      }
    });
    if (mounted) setState(() => busy = false);
  }

  Widget field(
    TextEditingController c,
    String label, {
    bool hide = false,
    IconData? icon,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: hide,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon, color: coral),
          ),
        ),
      );

  Widget pick(
    String label,
    String value,
    Map<String, String> items,
    void Function(String) onChanged,
  ) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<String>(
          key: ValueKey('$label-$value'),
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final i in items.entries)
              DropdownMenuItem(value: i.key, child: Text(i.value)),
          ],
          onChanged: (v) {
            if (v != null) setState(() => onChanged(v));
          },
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.onBack == null
            ? null
            : AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  onPressed: widget.onBack,
                ),
                title: Text(signup ? 'Create Account' : 'Welcome Back'),
              ),
        body: Page(
          children: [
            const SizedBox(height: 8),
            const Banner2(
              'SmartQ',
              'Your turn, without the waiting line',
              icon: Icons.confirmation_number_rounded,
            ),
            const SizedBox(height: 6),
            // Pill toggle between Log in and Sign up
            Container(
              padding: const EdgeInsets.all(4),
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: softPink,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeTab(
                      label: 'Log in',
                      active: !signup,
                      onTap: busy ? null : () => setState(() => signup = false),
                    ),
                  ),
                  Expanded(
                    child: _ModeTab(
                      label: 'Sign up',
                      active: signup,
                      onTap: busy ? null : () => setState(() => signup = true),
                    ),
                  ),
                ],
              ),
            ),
            field(email, 'Email', icon: Icons.mail_outline_rounded),
            field(
              pass,
              'Password (6+ characters)',
              hide: true,
              icon: Icons.lock_outline_rounded,
            ),
            if (signup)
              pick(
                'Register as',
                role,
                {
                  'customer': 'Customer',
                  'staff': 'Staff',
                  'admin': 'Admin',
                },
                (v) => role = v,
              ),
            if (signup && role == 'admin') ...[
              pick(
                'Category',
                category,
                {for (final c in categories.keys) c: c},
                (v) => category = v,
              ),
              field(org, 'Organization name', icon: Icons.storefront_rounded),
              field(branch, 'Branch', icon: Icons.location_on_outlined),
            ],
            if (signup && role == 'staff')
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: softPink,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cardBorder),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: coral, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'After signing up, choose your organization to send a staff request.',
                        style: TextStyle(fontSize: 12, color: ink),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : submit,
                child: Text(
                  busy
                      ? 'Please wait...'
                      : (signup ? 'Create Account' : 'Log in'),
                ),
              ),
            ),
          ],
        ),
      );
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback? onTap;
  const _ModeTab({required this.label, required this.active, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? coral : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : muted,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
      );
}
