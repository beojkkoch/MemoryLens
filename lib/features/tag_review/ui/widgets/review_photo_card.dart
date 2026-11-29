import 'package:flutter/material.dart';

import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/ui/widgets/tag_chip.dart';
import 'package:memorylens/theme/app_theme.dart';

/// A photo of the review: its image, its title and its tags as chips
/// (HU-16, CA3). The first chip has the category and, for an invoice, its
/// purchase type and total (CA4).
class ReviewPhotoCard extends StatelessWidget {
  final ReviewPhoto photo;

  const ReviewPhotoCard({super.key, required this.photo});

  @override
  Widget build(BuildContext context) {
    final summary = photo.summary;
    final title = photo.title;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: _Image(photo: photo),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (summary != null)
                      TagChip(label: summary, highlighted: true),
                    for (final tag in photo.otherTags) TagChip(label: tag),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The thumbnail, cropped to the center. One that does not load is a gray
/// box with an image icon, and the rest of the list goes on.
class _Image extends StatelessWidget {
  final ReviewPhoto photo;

  const _Image({required this.photo});

  @override
  Widget build(BuildContext context) {
    final url = photo.thumbnailUrl;
    final title = photo.title ?? 'foto';
    return Semantics(
      image: true,
      label: title,
      excludeSemantics: true,
      child: url == null
          ? const _ImageBox(broken: true)
          : Image.network(
              url,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : const _ImageBox(),
              errorBuilder: (_, _, _) => const _ImageBox(broken: true),
            ),
    );
  }
}

class _ImageBox extends StatelessWidget {
  final bool broken;

  const _ImageBox({this.broken = false});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.border,
      child: broken
          ? const Center(
              child: Icon(Icons.image_outlined, color: AppColors.textSecondary),
            )
          : const SizedBox.expand(),
    );
  }
}
