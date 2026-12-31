import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../providers/org_provider.dart';
import '../widgets/app_layout.dart';

// Shown to staff while picking an organization, waiting for approval, or rejected
class StaffStatusScreen extends ConsumerStatefulWidget {
  final AppUser user;
  const StaffStatusScreen(this.user, {super.key});

  @override
  ConsumerState<StaffStatusScreen> createState() => _StaffStatusScreenState();
}

class _StaffStatusScreenState extends ConsumerState<StaffStatusScreen> {
  String? selectedOrgId;
  bool changingOrg = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final needsPicker =
        user.orgId.isEmpty || user.status == 'rejected' || changingOrg;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff access'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => ref.read(authServiceProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: needsPicker ? _buildOrgPicker(user) : _buildWaiting(user),
    );
  }

  Widget _buildOrgPicker(AppUser user) {
    final orgsAsync = ref.watch(orgsProvider);
    return orgsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Page(
        children: [
          Text('Could not load organizations: $e'),
        ],
      ),
      data: (orgs) {
        final validValue = orgs.any((o) => o.id == selectedOrgId)
            ? selectedOrgId
            : null;
        return Page(
          children: [
            Banner2(
              user.status == 'rejected' ? 'Request rejected' : 'Join your team',
              user.status == 'rejected'
                  ? 'Select another organization or send a new request'
                  : 'Choose your organization to request staff access',
            ),
            if (orgs.isEmpty)
              const Text(
                'No organizations exist yet. Ask your admin to sign up first.',
              )
            else ...[
              DropdownButtonFormField<String>(
                key: ValueKey('org-${orgs.length}'),
                initialValue: validValue,
                decoration: const InputDecoration(labelText: 'Organization'),
                items: [
                  for (final o in orgs)
                    DropdownMenuItem(
                      value: o.id,
                      child: Text('${o.name}, ${o.branch}'),
                    ),
                ],
                onChanged: (v) => setState(() => selectedOrgId = v),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: validValue == null
                    ? null
                    : () => runAction(context, () async {
                          await ref
                              .read(firestoreServiceProvider)
                              .requestStaffOrg(user.uid, validValue);
                          if (mounted) setState(() => changingOrg = false);
                        }),
                child: const Text('Send staff request'),
              ),
            ],
            if (changingOrg)
              TextButton(
                onPressed: () => setState(() => changingOrg = false),
                child: const Text('Back'),
              ),
          ],
        );
      },
    );
  }

  Widget _buildWaiting(AppUser user) {
    final orgAsync = ref.watch(orgProvider(user.orgId));
    final orgLabel = orgAsync.when(
      loading: () => 'your organization',
      error: (_, _) => 'your organization',
      data: (o) => o == null ? 'your organization' : '${o.name} (${o.branch})',
    );

    return Page(
      children: [
        Banner2('Request pending', 'Waiting for admin approval'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.hourglass_top, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Your staff request for $orgLabel is ${user.status}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'This screen updates automatically as soon as the admin approves you.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        TextButton(
          onPressed: () => setState(() {
            selectedOrgId = user.orgId;
            changingOrg = true;
          }),
          child: const Text('Change organization'),
        ),
      ],
    );
  }
}
