import 'package:flutter/material.dart';

import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/ui/widgets/editable_tag_chip.dart';
import 'package:memorylens/features/tag_review/ui/widgets/tag_chip.dart';
import 'package:memorylens/theme/app_theme.dart';

/// A photo of the review: its image, its title and its tags as chips
/// (HU-16, CA3). The first chip has the category and, for an invoice, its
/// purchase type and total (CA4); it is corrected in the detail of the photo
/// (HU-30), so only the tags after it can be edited here (HU-17).
class ReviewPhotoCard extends StatelessWidget {
  final ReviewPhoto photo;

  /// The tag of this photo being edited, if any.
  final String? editingTag;

  /// The person tapped [tag] to edit it.
  final ValueChanged<String> onEditTag;

  /// The person left [text] in the field of [tag].
  final void Function(String tag, String text) onSubmitTag;

  const ReviewPhotoCard({
    super.key,
    required this.photo,
    required this.onEditTag,
    required this.onSubmitTag,
    this.editingTag,
  });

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
                    for (final tag in photo.otherTags)
                      EditableTagChip(
                        key: ValueKey('${photo.id}/$tag'),
                        label: tag,
                        editing: tag == editingTag,
                        onEdit: () => onEditTag(tag),
                        onSubmit: (text) => onSubmitTag(tag, text),
                      ),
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
