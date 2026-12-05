import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'notification_bell.dart';
import 'user_avatar.dart';
import 'pharma_logo.dart';

/// Encabezado de las pantallas que viven dentro de la navegación inferior.
class AppTabHeader extends StatelessWidget {
  const AppTabHeader({
    super.key,
    required this.title,
    this.showAvatar = true,
    this.leading,
    this.actions,
    this.showLogo = false,
    this.avatar,
  });

  final String title;
  final bool showAvatar;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showLogo;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    if (showLogo) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: PharmaLogo(height: 46),
                  ),
                ),
                const SizedBox(width: 12),
                if (showAvatar) const NotificationBell(),
                if (showAvatar) avatar ?? const UserAvatar(),
                ...?actions,
              ],
            ),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text(title, style: AppText.h2)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: leading != null
                ? Align(alignment: Alignment.centerLeft, child: leading)
                : null,
          ),
          Expanded(
            child: Center(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppText.h3,
                ),
              ),
            ),
          ),
          if (showAvatar) const NotificationBell(),
          if (actions != null)
            ...actions!
          else
            SizedBox(
              width: 48,
              child: showAvatar
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: avatar ?? const UserAvatar(size: 34),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

/// Barra superior de las pantallas que se abren con Navigator.push.
class AppPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppPageAppBar({
    super.key,
    required this.title,
    this.showAvatar = false,
    this.actions,
    this.avatar,
  });

  final String title;
  final bool showAvatar;
  final List<Widget>? actions;
  final Widget? avatar;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actions: [
        if (actions != null)
          ...actions!
        else if (showAvatar)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: avatar ?? const UserAvatar(size: 34)),
          ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1),
      ),
    );
  }
}
