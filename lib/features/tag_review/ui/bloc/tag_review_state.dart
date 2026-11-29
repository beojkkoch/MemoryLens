import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';

/// How the load of the review went.
enum TagReviewStatus { loading, ready, failure }

/// A change of a tag that could not be done: a rename (HU-17), a new tag, a
/// removal or its undo (HU-18), because of a rule or because the account will
/// not take it. The chips already show how things are.
class TagChangeFailure {
  final String message;

  const TagChangeFailure({required this.message});

  @override
  String toString() => 'TagChangeFailure($message)';
}

/// A tag the person just removed, for «Deshacer» (HU-18, CA6).
class RemovedTag {
  final String photoId;
  final String tag;

  /// Where it was among the tags of the photo.
  final int index;

  const RemovedTag({
    required this.photoId,
    required this.tag,
    required this.index,
  });

  @override
  String toString() => 'RemovedTag($photoId, $tag, $index)';
}

/// Where «Confirmar todo y salir» stands (HU-19).
enum ReviewConfirmStatus { idle, confirming, confirmed }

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
  final TagChangeFailure? tagFailure;

  /// The tag that was just removed. Not carried over either.
  final RemovedTag? removedTag;

  final ReviewConfirmStatus confirmStatus;

  /// The photos with changes the account does not have yet, kept on the
  /// device until they are saved (HU-19, CA4). Carried over.
  final Set<String> unsaved;

  /// Why the confirmation failed. Not carried over either.
  final String? confirmError;

  const TagReviewState({
    this.status = TagReviewStatus.loading,
    this.pendingCount = 0,
    this.list = ReviewList.empty,
    this.loadingMore = false,
    this.errorMessage,
    this.tagFailure,
    this.removedTag,
    this.confirmStatus = ReviewConfirmStatus.idle,
    this.confirmError,
    this.unsaved = const {},
  });

  TagReviewState copyWith({
    ReviewList? list,
    bool? loadingMore,
    TagChangeFailure? tagFailure,
    RemovedTag? removedTag,
    ReviewConfirmStatus? confirmStatus,
    String? confirmError,
    Set<String>? unsaved,
  }) {
    return TagReviewState(
      status: status,
      pendingCount: pendingCount,
      list: list ?? this.list,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: errorMessage,
      tagFailure: tagFailure,
      removedTag: removedTag,
      confirmStatus: confirmStatus ?? this.confirmStatus,
      confirmError: confirmError,
      unsaved: unsaved ?? this.unsaved,
    );
  }

  @override
  String toString() {
    return 'TagReviewState(status: ${status.name}, pending: $pendingCount, '
        'list: $list, loadingMore: $loadingMore, error: $errorMessage, '
        'tagFailure: $tagFailure, removedTag: $removedTag, '
        'confirm: ${confirmStatus.name}, confirmError: $confirmError, '
        'unsaved: $unsaved)';
  }
}
