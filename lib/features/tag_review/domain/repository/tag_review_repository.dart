import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';

abstract class TagReviewRepository {
  /// How many analyzed photos of the person wait for the review of their
  /// tags, for «N fotos listas» (HU-16, CA1).
  Future<int> countPending();

  /// Up to [limit] of the photos waiting for review, the newest analyzed
  /// first, leaving out the first [offset].
  Future<List<ReviewPhoto>> pending({required int offset, required int limit});

  /// Replaces the tag [from] of the photo [photoId] by [to], already
  /// confirmed, and returns the name it was saved with (HU-17, CA4).
  Future<String> renameTag(String photoId, String from, String to);
}
