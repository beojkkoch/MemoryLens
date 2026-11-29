import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Corrects a tag of a photo in the review (HU-17) and saves it in the
/// account, where the search uses it (CA4).
class RenameTagUseCase {
  static const tooLongMessage = 'La etiqueta puede tener hasta 50 caracteres';

  final TagReviewRepository _photos = sl();

  /// The tag as it will be saved, or null when there is nothing to save: an
  /// empty text keeps the tag it had (CA3), and so does the same one.
  static String? newTagFor(ReviewPhoto photo, String from, String text) {
    final tag = ReviewPhoto.normalizeTag(text);
    if (tag.isEmpty || tag == ReviewPhoto.normalizeTag(from)) return null;
    if (tag.length > ReviewPhoto.maxTagLength) {
      throw const AppException(tooLongMessage);
    }
    // No tag twice on the same photo, whatever the case (HU-18, CA3).
    if (photo.hasTag(tag)) {
      throw const AppException(ReviewPhoto.duplicateTagMessage);
    }
    return tag;
  }

  /// Saves [text] in place of [from] and returns the name it was saved
  /// with, or null when nothing changed.
  Future<String?> call(ReviewPhoto photo, String from, String text) async {
    final tag = newTagFor(photo, from, text);
    if (tag == null) return null;
    return _photos.renameTag(photo.id, from, tag);
  }
}
