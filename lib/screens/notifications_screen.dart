import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/queue_provider.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';
import 'track_token_screen.dart';

// Stored in-app notifications (turn is near, order accepted/preparing/ready, completed)
class NotificationsScreen extends ConsumerWidget {
  final bool showBack;
  const NotificationsScreen({super.key, this.showBack = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifsAsync = ref.watch(myNotificationsProvider);
    final fs = ref.read(firestoreServiceProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: showBack,
        title: const Text('Notifications'),
      ),
      body: notifsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Page(
          children: [Text('Could not load notifications: $e')],
        ),
        data: (items) => Page(
          children: [
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Column(
                  children: [
                    IconBadge(
                      icon: Icons.notifications_none_rounded,
                      size: 64,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'No notifications yet',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Updates about your turn and orders will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            for (final n in items)
              Card(
                color: n.read ? Colors.white : const Color(0xFFFDEEEE),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: _notifColor(n.type).withValues(alpha: 0.14),
                    child: Icon(
                      _notifIcon(n.type),
                      color: _notifColor(n.type),
                      size: 22,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          n.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!n.read)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: coral,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    n.body,
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  trailing:
                      const Icon(Icons.chevron_right_rounded, color: muted),
                  onTap: () async {
                    if (!n.read) {
                      await fs.markNotificationRead(n.id);
                    }
                    if (context.mounted) {
                      openScreen(context, TrackTokenScreen(n.tokenId));
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

IconData _notifIcon(String type) {
  switch (type) {
    case 'ready':
      return Icons.check_circle_rounded;
    case 'turn_near':
      return Icons.notifications_active_rounded;
    case 'accepted':
      return Icons.event_available_rounded;
    case 'preparing':
      return Icons.local_cafe_rounded;
    case 'completed':
      return Icons.info_rounded;
    default:
      return Icons.notifications_rounded;
  }
}

Color _notifColor(String type) {
  switch (type) {
    case 'ready':
      return liveGreen;
    case 'turn_near':
      return coral;
    case 'preparing':
      return starAmber;
    case 'accepted':
    case 'completed':
      return infoBlue;
    default:
      return coral;
  }
}
