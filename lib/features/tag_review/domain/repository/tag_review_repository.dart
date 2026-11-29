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

  /// Puts [tag] on the photo [photoId], already confirmed, and returns the
  /// name it was saved with (HU-18, CA2).
  Future<String> addTag(String photoId, String tag);

  /// Takes [tag] off the photo [photoId] (HU-18, CA5).
  Future<void> removeTag(String photoId, String tag);

  /// Marks as reviewed the photos waiting for review that were analyzed up
  /// to [upTo], all of them with no [upTo], and returns how many (HU-19). The
  /// ones analyzed later wait (HU-14, CA4).
  Future<int> confirmReview({DateTime? upTo});
}
