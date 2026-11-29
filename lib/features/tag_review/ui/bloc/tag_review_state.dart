import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';

/// How the load of the review went.
enum TagReviewStatus { loading, ready, failure }

/// Single state of the review of the tags (HU-16).
class TagReviewState {
  final TagReviewStatus status;

  /// How many photos wait for review, for «N fotos listas» (CA1). It counts
  /// every one, also the ones of the pages not loaded yet.
  final int pendingCount;

  /// The photos loaded so far.
  final ReviewList list;

  /// The next page is on its way.
  final bool loadingMore;

  /// Why the review could not be loaded.
  final String? errorMessage;

  const TagReviewState({
    this.status = TagReviewStatus.loading,
    this.pendingCount = 0,
    this.list = ReviewList.empty,
    this.loadingMore = false,
    this.errorMessage,
  });

  TagReviewState copyWith({ReviewList? list, bool? loadingMore}) {
    return TagReviewState(
      status: status,
      pendingCount: pendingCount,
      list: list ?? this.list,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: errorMessage,
    );
  }

  @override
  String toString() {
    return 'TagReviewState(status: ${status.name}, pending: $pendingCount, '
        'list: $list, loadingMore: $loadingMore, error: $errorMessage)';
  }
}
