import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/injection_container.dart';

/// Loads the photos the AI just analyzed with their tags, for the person to
/// check them (HU-16).
class TagReviewBloc extends Bloc<TagReviewEvent, TagReviewState> {
  final CountPendingReviewUseCase _countPending = sl();
  final GetPendingReviewUseCase _getPending = sl();
  final RenameTagUseCase _renameTag = sl();

  TagReviewBloc() : super(const TagReviewState()) {
    on<TagReviewStarted>(_onStarted);
    on<MoreReviewPhotosRequested>(_onMoreRequested);
    on<TagRenamed>(_onTagRenamed);
  }

  Future<void> _onStarted(
    TagReviewStarted event,
    Emitter<TagReviewState> emit,
  ) async {
    emit(const TagReviewState());
    try {
      // At the same time, so the first page shows fast.
      final results = await Future.wait<Object>([
        _countPending(),
        _getPending(),
      ]);
      final list = results[1] as ReviewList;
      final count = results[0] as int;
      emit(
        TagReviewState(
          status: TagReviewStatus.ready,
          // The count and the page are two reads; the list never shows more
          // photos than «N fotos listas» says.
          pendingCount: count < list.photos.length ? list.photos.length : count,
          list: list,
        ),
      );
    } catch (e, stack) {
      addError(e, stack);
      emit(
        TagReviewState(
          status: TagReviewStatus.failure,
          errorMessage: AppException.messageFor(e),
        ),
      );
    }
  }

  /// The next page, one at a time. A failure only stops the indicator: the
  /// next scroll tries again.
  Future<void> _onMoreRequested(
    MoreReviewPhotosRequested event,
    Emitter<TagReviewState> emit,
  ) async {
    if (state.status != TagReviewStatus.ready ||
        state.loadingMore ||
        !state.list.hasMore) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    try {
      final list = await _getPending.next(state.list);
      emit(state.copyWith(list: list, loadingMore: false));
    } catch (e, stack) {
      if (!_isConnectionProblem(e)) addError(e, stack);
      emit(state.copyWith(loadingMore: false));
    }
  }

  /// HU-17: the chip shows the new tag right away and then it is saved in
  /// the account. If saving fails the chip goes back to the tag it had and
  /// the person is told, with «Reintentar» when it is worth trying again.
  Future<void> _onTagRenamed(
    TagRenamed event,
    Emitter<TagReviewState> emit,
  ) async {
    final photo = _photo(event.photoId);
    if (photo == null || !photo.hasTag(event.from)) return;

    final String? tag;
    try {
      tag = RenameTagUseCase.newTagFor(photo, event.from, event.text);
    } catch (e) {
      // A rule the person can fix: nothing changes and nothing is reported.
      emit(state.copyWith(renameFailure: _failure(event, e, canRetry: false)));
      return;
    }
    // An empty text, or the same tag, keeps the tag it had (CA3).
    if (tag == null) return;

    emit(
      state.copyWith(list: _withPhoto(photo.withTagRenamed(event.from, tag))),
    );
    try {
      final saved = await _renameTag(photo, event.from, tag);
      // The account may write it a bit differently.
      if (saved != null && saved != tag) {
        _replace(event.photoId, tag, saved, emit);
      }
    } catch (e, stack) {
      final technical = e is! AppException || e.technical;
      if (technical && !_isConnectionProblem(e)) addError(e, stack);
      _replace(
        event.photoId,
        tag,
        event.from,
        emit,
        failure: _failure(
          TagRenamed(event.photoId, event.from, tag),
          e,
          canRetry: technical,
        ),
      );
    }
  }

  /// Puts back [to] in place of [from] on the photo as it is now, so a
  /// change made meanwhile to another tag is kept.
  void _replace(
    String photoId,
    String from,
    String to,
    Emitter<TagReviewState> emit, {
    TagRenameFailure? failure,
  }) {
    final photo = _photo(photoId);
    if (photo == null) return;
    emit(
      state.copyWith(
        list: _withPhoto(photo.withTagRenamed(from, to)),
        renameFailure: failure,
      ),
    );
  }

  ReviewPhoto? _photo(String id) {
    return state.list.photos.where((photo) => photo.id == id).firstOrNull;
  }

  ReviewList _withPhoto(ReviewPhoto changed) {
    return ReviewList(
      photos: [
        for (final photo in state.list.photos)
          photo.id == changed.id ? changed : photo,
      ],
      hasMore: state.list.hasMore,
    );
  }

  TagRenameFailure _failure(
    TagRenamed event,
    Object error, {
    required bool canRetry,
  }) {
    return TagRenameFailure(
      photoId: event.photoId,
      from: event.from,
      to: event.text,
      message: canRetry
          ? 'No pudimos guardar la etiqueta'
          : AppException.messageFor(error),
      canRetry: canRetry,
    );
  }

  bool _isConnectionProblem(Object error) {
    return error is AppException &&
        (error.kind == AppErrorKind.network ||
            error.kind == AppErrorKind.timeout);
  }
}
