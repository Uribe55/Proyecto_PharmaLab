import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailingLabel,
    this.onTrailingTap,
    this.caption,
  });

  final String title;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(header: true, child: Text(title, style: AppText.h3)),
        if (caption != null) Text(caption!, style: AppText.meta),
        if (trailingLabel != null)
          TextButton(
            onPressed: onTrailingTap,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(trailingLabel!),
          ),
      ],
    );
  }
}
