import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Takes a wrong tag off a photo (HU-18, CA5), so it does not show in the
/// searches. The photo can be left with no tags (CA7).
class RemoveTagUseCase {
  final TagReviewRepository _photos = sl();

  Future<void> call(String photoId, String tag) {
    return _photos.removeTag(photoId, tag);
  }
}
