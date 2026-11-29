import 'package:flutter/material.dart';

import 'package:memorylens/theme/app_theme.dart';

/// Strip that says the new photos of the device are being analyzed (HU-11).
class NewPhotosProgress extends StatelessWidget {
  final int count;

  const NewPhotosProgress({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: AppColors.background,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text(
                count == 1
                    ? 'Analizando 1 foto nueva…'
                    : 'Analizando $count fotos nuevas…',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppColors.primary,
              backgroundColor: AppColors.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// «N nuevas fotos analizadas. Revisar etiquetas» over the grid (HU-14).
/// N is the photos waiting for review. The whole notice opens the review
/// (CA3), and it has no close button: it goes away when the review is
/// confirmed (CA4).
class NewPhotosNotice extends StatelessWidget {
  final int count;
  final VoidCallback onReview;

  const NewPhotosNotice({
    super.key,
    required this.count,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final text = count == 1
        ? '1 nueva foto analizada.'
        : '$count nuevas fotos analizadas.';
    return Semantics(
      liveRegion: true,
      button: true,
      label: '$text Revisar etiquetas',
      excludeSemantics: true,
      onTap: onReview,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Material(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onReview,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    size: 18,
                    color: AppColors.secondaryForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondaryForeground,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.secondaryForeground,
                    ),
                    onPressed: onReview,
                    child: const Text('Revisar etiquetas'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
