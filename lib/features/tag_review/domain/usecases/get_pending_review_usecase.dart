import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// The photos the AI just analyzed with their tags, for the review (HU-16).
/// They come in pages, so the list stays fast after a large first scan.
class GetPendingReviewUseCase {
  /// Photos of each page.
  static const pageSize = 30;

  final TagReviewRepository _photos = sl();

  /// The first page.
  Future<ReviewList> call() {
    return next(ReviewList.empty);
  }

  /// [current] plus the page that follows it. A photo that shows up twice,
  /// because the list changed between two pages, is left out.
  Future<ReviewList> next(ReviewList current) async {
    final page = await _photos.pending(
      offset: current.photos.length,
      limit: pageSize,
    );
    final ids = {for (final photo in current.photos) photo.id};
    return ReviewList(
      photos: <ReviewPhoto>[
        ...current.photos,
        ...page.where((photo) => ids.add(photo.id)),
      ],
      hasMore: page.length == pageSize,
    );
  }
}
