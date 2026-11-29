import 'package:flutter/material.dart';

import 'package:memorylens/theme/app_theme.dart';

/// A tag of a photo in the review (HU-16, CA3). [highlighted] is the first
/// chip, with the category and the invoice data (CA4).
class TagChip extends StatelessWidget {
  final String label;
  final bool highlighted;

  const TagChip({super.key, required this.label, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.secondary : AppColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
          color: AppColors.secondaryForeground,
        ),
      ),
    );
  }
}
