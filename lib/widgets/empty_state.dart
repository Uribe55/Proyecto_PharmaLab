import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isError ? AppColors.dangerBackground : AppColors.mint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              size: 26,
              color: isError ? AppColors.danger : AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(title, textAlign: TextAlign.center, style: AppText.h2),
          ),
          const SizedBox(height: 8),
          Text(description, textAlign: TextAlign.center, style: AppText.muted),
          if (action != null) ...[
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: action),
          ],
        ],
      ),
    );
  }
}
