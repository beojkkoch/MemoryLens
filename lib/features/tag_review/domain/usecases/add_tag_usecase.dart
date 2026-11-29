import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';

/// The rules of a tag the AI did not give a photo (HU-18). It is saved in
/// the account, where the search uses it, by SaveTagChangesUseCase.
class AddTagUseCase {
  /// The tag as it will be saved, or null when the field was left empty and
  /// there is nothing to add.
  static String? newTagFor(ReviewPhoto photo, String text) {
    final tag = ReviewPhoto.normalizeTag(text);
    if (tag.isEmpty) return null;
    if (tag.length > ReviewPhoto.maxTagLength) {
      throw const AppException(RenameTagUseCase.tooLongMessage);
    }
    // No tag twice on the same photo, whatever the case (CA3).
    if (photo.hasTag(tag)) {
      throw const AppException(ReviewPhoto.duplicateTagMessage);
    }
    // At most 10 tags (CA4).
    if (!photo.canAddTag) {
      throw const AppException(ReviewPhoto.tooManyTagsMessage);
    }
    return tag;
  }
}
