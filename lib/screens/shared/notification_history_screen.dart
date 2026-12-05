import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/order.dart';
import '../../services/notification_service.dart';
import '../../services/push_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';

/// Historial de avisos de pedidos, aislado por la cuenta en sesión.
class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  State<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  @override
  void initState() {
    super.initState();
    NotificationService.instance.markAllRead();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageAppBar(
        title: 'Notificaciones',
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'Copiar FID (solo debug)',
              icon: const Icon(Icons.fingerprint_rounded),
              onPressed: _copyFid,
            ),
          if (kDebugMode)
            IconButton(
              tooltip: 'Copiar token FCM (solo debug)',
              icon: const Icon(Icons.vpn_key_outlined),
              onPressed: _copyToken,
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: NotificationService.instance,
        builder: (context, _) {
          final notifications = NotificationService.instance.history;
          if (notifications.isEmpty) return const _EmptyHistory();
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            itemCount: notifications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) =>
                _NotificationTile(notification: notifications[index]),
          );
        },
      ),
    );
  }

  Future<void> _copyFid() async {
    final fid = PushService.instance.fid;
    final messenger = ScaffoldMessenger.of(context);
    if (fid == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('El FID aún no está disponible.')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: fid));
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('FID copiado al portapapeles.')),
    );
  }

  Future<void> _copyToken() async {
    final token = await PushService.instance.debugToken();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (token == null || token.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('El token FCM aún no está disponible.')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: token));
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Token FCM copiado al portapapeles.')),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.primary,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin notificaciones todavía',
            textAlign: TextAlign.center,
            style: AppText.h3,
          ),
          const SizedBox(height: 8),
          const Text(
            'Aquí aparecerán los cambios de estado de tus pedidos y las '
            'entregas asignadas.',
            textAlign: TextAlign.center,
            style: AppText.muted,
          ),
        ],
      ),
    ),
  );
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = _styleFor(notification.status);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.orderNumber.isEmpty
                            ? 'PharmaLab'
                            : 'Pedido ${notification.orderNumber}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Text(
                      _shortDateTime(notification.createdAt),
                      style: AppText.meta,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(notification.message, style: AppText.muted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static (IconData, Color, Color) _styleFor(OrderStatus? status) =>
      switch (status) {
        OrderStatus.pendiente => (
          Icons.hourglass_top_rounded,
          AppColors.pendingText,
          AppColors.pendingBackground,
        ),
        OrderStatus.aprobado => (
          Icons.verified_outlined,
          AppColors.approvedText,
          AppColors.approvedBackground,
        ),
        OrderStatus.enRuta => (
          Icons.local_shipping_outlined,
          AppColors.lavenderInk,
          AppColors.lavender,
        ),
        OrderStatus.entregado => (
          Icons.check_circle_outline_rounded,
          AppColors.successText,
          AppColors.successBackground,
        ),
        OrderStatus.fallida || OrderStatus.reprogramado => (
          Icons.error_outline_rounded,
          AppColors.danger,
          AppColors.dangerBackground,
        ),
        OrderStatus.cancelado => (
          Icons.cancel_outlined,
          AppColors.danger,
          AppColors.dangerBackground,
        ),
        null => (
          Icons.notifications_none_rounded,
          AppColors.primary,
          AppColors.mint,
        ),
      };

  static String _shortDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month $hour:$minute';
  }
}
