import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/org_provider.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';

class StaffRequestsScreen extends ConsumerWidget {
  final String orgId;
  const StaffRequestsScreen(this.orgId, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(staffRequestsProvider(orgId));

    return Scaffold(
      appBar: AppBar(title: const Text('Staff Requests')),
      body: requestsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Page(
          children: [Text('Could not load staff requests: $e')],
        ),
        data: (users) => Page(
          children: [
            if (users.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No staff requests yet.'),
                ),
              ),
            for (final u in users)
              Card(
                child: ListTile(
                  leading: const IconBadge(icon: Icons.person_rounded, size: 44),
                  title: Text(u.email,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusBadge(
                        u.status.toUpperCase(),
                        color: u.status == 'approved'
                            ? liveGreen
                            : u.status == 'rejected'
                                ? coralDark
                                : starAmber,
                      ),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Approve',
                        icon: Icon(
                          Icons.check_circle_rounded,
                          color: u.status == 'approved' ? cardBorder : liveGreen,
                        ),
                        onPressed: u.status == 'approved'
                            ? null
                            : () => runAction(
                                  context,
                                  () => ref
                                      .read(firestoreServiceProvider)
                                      .updateStaffStatus(u.uid, 'approved'),
                                ),
                      ),
                      IconButton(
                        tooltip: 'Reject or remove',
                        icon: Icon(
                          Icons.cancel_rounded,
                          color: u.status == 'rejected' ? cardBorder : coralDark,
                        ),
                        onPressed: u.status == 'rejected'
                            ? null
                            : () => runAction(
                                  context,
                                  () => ref
                                      .read(firestoreServiceProvider)
                                      .updateStaffStatus(u.uid, 'rejected'),
                                ),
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
