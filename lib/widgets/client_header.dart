import 'package:flutter/material.dart';

import 'app_header.dart';
import 'client_avatar.dart';

class ClientTabHeader extends StatelessWidget {
  const ClientTabHeader({
    super.key,
    required this.title,
    this.showAvatar = true,
    this.leading,
    this.actions,
  });

  final String title;
  final bool showAvatar;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => AppTabHeader(
    title: title,
    showAvatar: showAvatar,
    leading: leading,
    actions: actions,
    avatar: const ClientAvatar(size: 34),
  );
}

class ClientPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ClientPageAppBar({
    super.key,
    required this.title,
    this.showAvatar = false,
    this.actions,
  });

  final String title;
  final bool showAvatar;
  final List<Widget>? actions;

  AppPageAppBar get _bar => AppPageAppBar(
    title: title,
    showAvatar: showAvatar,
    actions: actions,
    avatar: const ClientAvatar(size: 34),
  );

  @override
  Size get preferredSize => _bar.preferredSize;

  @override
  Widget build(BuildContext context) => _bar;
}
