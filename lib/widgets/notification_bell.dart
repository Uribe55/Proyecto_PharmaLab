import 'package:flutter/material.dart';

import '../screens/shared/notification_history_screen.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// Campana con acceso al historial de avisos de la cuenta activa.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: NotificationService.instance,
      builder: (context, _) {
        final unread = NotificationService.instance.unreadCount;
        return Tooltip(
          message: 'Notificaciones',
          child: IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationHistoryScreen(),
              ),
            ),
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              backgroundColor: AppColors.danger,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.ink,
              ),
            ),
          ),
        );
      },
    );
  }
}
