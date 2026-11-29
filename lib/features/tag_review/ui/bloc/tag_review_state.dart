import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';

/// How the load of the review went.
enum TagReviewStatus { loading, ready, failure }

/// A tag that could not be changed (HU-17). The chip already went back to
/// [from]; with [canRetry] the person can send [to] again without typing it.
class TagRenameFailure {
  final String photoId;
  final String from;
  final String to;
  final String message;

  /// False for a rule the person has to fix, like a repeated tag.
  final bool canRetry;

  const TagRenameFailure({
    required this.photoId,
    required this.from,
    required this.to,
    required this.message,
    required this.canRetry,
  });

  @override
  String toString() {
    return 'TagRenameFailure($photoId, $from -> $to, $message, '
        'canRetry: $canRetry)';
  }
}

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

  /// Why the last change of a tag failed. It is not carried over, so every
  /// change of the state clears it after it was shown.
  final TagRenameFailure? renameFailure;

  const TagReviewState({
    this.status = TagReviewStatus.loading,
    this.pendingCount = 0,
    this.list = ReviewList.empty,
    this.loadingMore = false,
    this.errorMessage,
    this.renameFailure,
  });

  TagReviewState copyWith({
    ReviewList? list,
    bool? loadingMore,
    TagRenameFailure? renameFailure,
  }) {
    return TagReviewState(
      status: status,
      pendingCount: pendingCount,
      list: list ?? this.list,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: errorMessage,
      renameFailure: renameFailure,
    );
  }

  @override
  String toString() {
    return 'TagReviewState(status: ${status.name}, pending: $pendingCount, '
        'list: $list, loadingMore: $loadingMore, error: $errorMessage, '
        'renameFailure: $renameFailure)';
  }
}
