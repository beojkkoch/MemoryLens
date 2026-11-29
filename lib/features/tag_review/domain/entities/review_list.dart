import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';

/// The part of the photos waiting for review that is already loaded. They
/// come in pages, since after the first scan there can be hundreds.
class ReviewList {
  static const empty = ReviewList(photos: [], hasMore: false);

  /// The newest analyzed first.
  final List<ReviewPhoto> photos;

  /// Whether there are more pages to load.
  final bool hasMore;

  const ReviewList({required this.photos, required this.hasMore});

  @override
  String toString() => 'ReviewList(${photos.length}, hasMore: $hasMore)';
}
