import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/usecases/add_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/confirm_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/remove_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/injection_container.dart';

/// Loads the photos the AI just analyzed with their tags, for the person to
/// check them (HU-16), and corrects, adds and removes their tags (HU-17,
/// HU-18).
///
/// Every change of a tag shows right away and then is saved in the account.
/// The saves go one after the other, in the order the person made them, so
/// a quick «Deshacer» never reaches the account before the removal it undoes.
class TagReviewBloc extends Bloc<TagReviewEvent, TagReviewState> {
  static const saveErrorMessage = 'No pudimos guardar la etiqueta';
  static const removeErrorMessage = 'No pudimos eliminar la etiqueta';

  final CountPendingReviewUseCase _countPending = sl();
  final GetPendingReviewUseCase _getPending = sl();
  final RenameTagUseCase _renameTag = sl();
  final AddTagUseCase _addTag = sl();
  final RemoveTagUseCase _removeTag = sl();
  final ConfirmReviewUseCase _confirmReview = sl();

  /// The last save waiting or on its way. The next one starts after it.
  Future<void> _saves = Future<void>.value();

  /// The tags of each photo as the account has them, for the photos with
  /// changes. A failed save puts the photo back to this.
  final Map<String, ReviewPhoto> _confirmed = {};

  /// Bumped when a save of the photo fails, so the saves of that photo still
  /// waiting are dropped.
  final Map<String, int> _epochs = {};

  TagReviewBloc() : super(const TagReviewState()) {
    on<TagReviewStarted>(_onStarted);
    on<MoreReviewPhotosRequested>(_onMoreRequested);
    on<TagRenamed>(_onTagRenamed);
    on<TagAdded>(_onTagAdded);
    on<TagRemoved>(_onTagRemoved);
    on<TagRemovalUndone>(_onRemovalUndone);
    on<ReviewConfirmed>(_onConfirmed);
  }

  Future<void> _onStarted(
    TagReviewStarted event,
    Emitter<TagReviewState> emit,
  ) async {
    emit(const TagReviewState());
    _confirmed.clear();
    _epochs.clear();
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

  /// HU-17: a corrected tag. If saving fails the chips go back to what the
  /// account has.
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
      _tellRule(e, emit);
      return;
    }
    // An empty text, or the same tag, keeps the tag it had (CA3).
    if (tag == null) return;

    _remember(photo);
    _change(event.photoId, (p) => p.withTagRenamed(event.from, tag!), emit);
    await _save(
      event.photoId,
      () => _renameTag(photo, event.from, tag!),
      saved: (p, name) => p.withTagRenamed(event.from, name ?? tag!),
      // The account may write it a bit differently.
      shown: (name) => name != null && name != tag
          ? (p) => p.withTagRenamed(tag!, name)
          : null,
      emit,
      message: saveErrorMessage,
      retry: TagRenamed(event.photoId, event.from, tag),
    );
  }

  /// HU-18: a new tag goes after the others (CA2).
  Future<void> _onTagAdded(TagAdded event, Emitter<TagReviewState> emit) async {
    final photo = _photo(event.photoId);
    if (photo == null) return;

    final String? tag;
    try {
      tag = AddTagUseCase.newTagFor(photo, event.text);
    } catch (e) {
      _tellRule(e, emit);
      return;
    }
    // An empty field adds nothing.
    if (tag == null) return;

    _remember(photo);
    _change(event.photoId, (p) => p.withTagAdded(tag!), emit);
    await _save(
      event.photoId,
      () => _addTag(photo, tag!),
      saved: (p, name) => p.withTagAdded(name ?? tag!),
      shown: (name) => name != null && name != tag
          ? (p) => p.withTagRenamed(tag!, name)
          : null,
      emit,
      message: saveErrorMessage,
      retry: TagAdded(event.photoId, tag),
    );
  }

  /// HU-18: the chip goes away at once (CA5) and «Deshacer» can bring it
  /// back to the same place (CA6).
  Future<void> _onTagRemoved(
    TagRemoved event,
    Emitter<TagReviewState> emit,
  ) async {
    final photo = _photo(event.photoId);
    final index = photo?.indexOfTag(event.tag) ?? -1;
    if (photo == null || index < 0) return;
    final tag = photo.tags[index];

    _remember(photo);
    _change(
      event.photoId,
      (p) => p.withTagRemoved(tag),
      emit,
      removed: RemovedTag(photoId: event.photoId, tag: tag, index: index),
    );
    await _save<void>(
      event.photoId,
      () => _removeTag(event.photoId, tag),
      saved: (p, _) => p.withTagRemoved(tag),
      emit,
      message: removeErrorMessage,
      retry: TagRemoved(event.photoId, tag),
    );
  }

  /// HU-18, CA6: the removed tag back where it was.
  Future<void> _onRemovalUndone(
    TagRemovalUndone event,
    Emitter<TagReviewState> emit,
  ) async {
    final photo = _photo(event.photoId);
    if (photo == null || photo.hasTag(event.tag)) return;
    try {
      // Another tag may have taken its room meanwhile.
      AddTagUseCase.newTagFor(photo, event.tag);
    } catch (e) {
      _tellRule(e, emit);
      return;
    }

    _remember(photo);
    _change(
      event.photoId,
      (p) => p.withTagRestored(event.tag, event.index),
      emit,
    );
    await _save(
      event.photoId,
      () => _addTag(photo, event.tag),
      saved: (p, _) => p.withTagRestored(event.tag, event.index),
      emit,
      message: saveErrorMessage,
      retry: TagRemovalUndone(event.photoId, event.tag, event.index),
    );
  }

  /// HU-19: the photos waiting for review are reviewed, and the screen goes
  /// back to Recuerdos, whose notice goes away (HU-14, CA4). It goes after
  /// the saves of tags still on their way, so none is left behind.
  Future<void> _onConfirmed(
    ReviewConfirmed event,
    Emitter<TagReviewState> emit,
  ) async {
    if (state.confirmStatus != ReviewConfirmStatus.idle) return;
    emit(state.copyWith(confirmStatus: ReviewConfirmStatus.confirming));
    try {
      await _inOrder(_confirmReview.call);
      emit(state.copyWith(confirmStatus: ReviewConfirmStatus.confirmed));
    } catch (e, stack) {
      if (!_isConnectionProblem(e)) addError(e, stack);
      emit(
        state.copyWith(
          confirmStatus: ReviewConfirmStatus.idle,
          confirmError: AppException.messageFor(e),
        ),
      );
    }
  }

  /// Keeps [photo] as the account has it, before its first change. Later
  /// changes are on top of what shows, so only the saves move this copy.
  void _remember(ReviewPhoto photo) {
    _confirmed.putIfAbsent(photo.id, () => photo);
  }

  /// Saves a change of [photoId] that already shows, after every save asked
  /// before it.
  ///
  /// [saved] applies the change to the copy of what the account has, with
  /// the name the account answered; [shown] fixes the chip when the account
  /// wrote it differently.
  ///
  /// When it fails, the photo goes back to what the account has, and the
  /// saves of that photo still waiting are dropped: they were made on top of
  /// this one, so sent alone they would leave the chips and the account
  /// apart (a second edit of a tag the account never renamed).
  Future<void> _save<T>(
    String photoId,
    Future<T> Function() save,
    Emitter<TagReviewState> emit, {
    required ReviewPhoto Function(ReviewPhoto, T?) saved,
    ReviewPhoto Function(ReviewPhoto)? Function(T?)? shown,
    required String message,
    required TagReviewEvent retry,
  }) async {
    final epoch = _epochs[photoId] ?? 0;
    final T result;
    try {
      result = await _inOrder(() async {
        if ((_epochs[photoId] ?? 0) != epoch) throw const _Dropped();
        try {
          return await save();
        } catch (_) {
          // Here and not below: the next save of the queue starts as soon as
          // this one ends, before the code after the await runs.
          _epochs[photoId] = epoch + 1;
          rethrow;
        }
      });
    } on _Dropped {
      return;
    } catch (e, stack) {
      final technical = e is! AppException || e.technical;
      if (technical && !_isConnectionProblem(e)) addError(e, stack);
      final account = _confirmed[photoId];
      _change(
        photoId,
        (p) => account ?? p,
        emit,
        failure: technical
            ? TagChangeFailure(message: message, retry: retry)
            : TagChangeFailure(message: AppException.messageFor(e)),
      );
      return;
    }
    final account = _confirmed[photoId];
    if (account != null) _confirmed[photoId] = saved(account, result);
    final fix = shown?.call(result);
    if (fix != null) _change(photoId, fix, emit);
  }

  /// Runs [save] after every save asked before it.
  Future<T> _inOrder<T>(Future<T> Function() save) {
    final result = _saves.then((_) => save());
    _saves = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Shows [change] on the photo as it is now, so a change made meanwhile to
  /// another tag is kept.
  void _change(
    String photoId,
    ReviewPhoto Function(ReviewPhoto) change,
    Emitter<TagReviewState> emit, {
    TagChangeFailure? failure,
    RemovedTag? removed,
  }) {
    final photo = _photo(photoId);
    if (photo == null) return;
    emit(
      state.copyWith(
        list: _withPhoto(change(photo)),
        tagFailure: failure,
        removedTag: removed,
      ),
    );
  }

  /// A rule the person can fix: nothing changes and nothing is reported.
  void _tellRule(Object error, Emitter<TagReviewState> emit) {
    emit(
      state.copyWith(
        tagFailure: TagChangeFailure(message: AppException.messageFor(error)),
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

  bool _isConnectionProblem(Object error) {
    return error is AppException &&
        (error.kind == AppErrorKind.network ||
            error.kind == AppErrorKind.timeout);
  }
}

/// A save left out because an earlier one of the same photo failed.
class _Dropped implements Exception {
  const _Dropped();
}
