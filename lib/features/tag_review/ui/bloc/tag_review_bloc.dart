import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';
import 'package:memorylens/features/tag_review/domain/usecases/add_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/confirm_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/save_tag_changes_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/injection_container.dart';

/// Loads the photos the AI just analyzed with their tags, for the person to
/// check them (HU-16), corrects, adds and removes their tags (HU-17, HU-18)
/// and confirms the review (HU-19).
///
/// Every change of a tag shows right away, goes to a queue on the device and
/// is saved in the account from there, in the order the person made it
/// (HU-19, CA5). With no connection the changes stay on screen and in the
/// queue, marked as not saved, and go up on their own when it comes back,
/// also after the app was closed (CA4, CA7). Only a change the account will
/// not take, like a tag repeated from another device, is undone.
class TagReviewBloc extends Bloc<TagReviewEvent, TagReviewState> {
  static const saveErrorMessage = SaveTagChangesUseCase.failedMessage;

  /// «Confirmar todo y salir» could not save the changes first (CA4).
  static const unsavedConfirmMessage =
      'No pudimos guardar tus cambios. Revisa tu conexión e inténtalo de '
      'nuevo; tus cambios siguen aquí.';

  final CountPendingReviewUseCase _countPending = sl();
  final GetPendingReviewUseCase _getPending = sl();
  final ConfirmReviewUseCase _confirmReview = sl();
  final SaveTagChangesUseCase _changes = sl();

  late final StreamSubscription<TagSaveResult> _passes;

  /// Each photo with changes as the account has it, before the changes on
  /// screen. A change the account will not take puts the photo back to this.
  final Map<String, ReviewPhoto> _account = {};

  /// When the newest photo the review showed was analyzed. Confirming marks
  /// up to it, so a photo analyzed meanwhile keeps waiting (CA6).
  DateTime? _upTo;

  TagReviewBloc() : super(const TagReviewState()) {
    on<TagReviewStarted>(_onStarted);
    on<MoreReviewPhotosRequested>(_onMoreRequested);
    on<TagRenamed>(_onTagRenamed);
    on<TagAdded>(_onTagAdded);
    on<TagRemoved>(_onTagRemoved);
    on<TagRemovalUndone>(_onRemovalUndone);
    on<TagChangesSaved>(_onChangesSaved);
    on<ReviewConfirmed>(_onConfirmed);
    _passes = _changes.results.listen((result) {
      if (!isClosed) add(TagChangesSaved(result));
    });
  }

  @override
  Future<void> close() async {
    await _passes.cancel();
    return super.close();
  }

  Future<void> _onStarted(
    TagReviewStarted event,
    Emitter<TagReviewState> emit,
  ) async {
    emit(const TagReviewState());
    _account.clear();
    try {
      // At the same time, so the first page shows fast.
      final results = await Future.wait<Object>([
        _countPending(),
        _getPending(),
        _changes.pending(),
      ]);
      final loaded = results[1] as ReviewList;
      final count = results[0] as int;
      final waiting = results[2] as List<TagChange>;
      _upTo = loaded.photos.isEmpty ? null : loaded.photos.first.analyzedAt;
      emit(
        TagReviewState(
          status: TagReviewStatus.ready,
          // The count and the page are two reads; the list never shows more
          // photos than «N fotos listas» says.
          pendingCount: count < loaded.photos.length
              ? loaded.photos.length
              : count,
          list: _withWaiting(loaded, waiting),
          unsaved: {for (final change in waiting) change.photoId},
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
      return;
    }
    // What was left from the last time goes up now (CA7).
    unawaited(_changes());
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
      final waiting = await _changes.pending();
      emit(
        state.copyWith(list: _withWaiting(list, waiting), loadingMore: false),
      );
    } catch (e, stack) {
      if (!_isConnectionProblem(e)) addError(e, stack);
      emit(state.copyWith(loadingMore: false));
    }
  }

  /// [list] as the account has it, with the changes still waiting on top,
  /// so nothing the person did is missing (CA7). The photos as they came are
  /// kept to undo a change the account will not take.
  ReviewList _withWaiting(ReviewList list, List<TagChange> waiting) {
    if (waiting.isEmpty) return list;
    return ReviewList(
      photos: [for (final photo in list.photos) _withChangesOf(photo, waiting)],
      hasMore: list.hasMore,
    );
  }

  ReviewPhoto _withChangesOf(ReviewPhoto photo, List<TagChange> waiting) {
    final mine = waiting.where((c) => c.photoId == photo.id).toList();
    if (mine.isEmpty) return photo;
    final account = _account.putIfAbsent(photo.id, () => photo);
    return mine.fold(account, (p, change) => change.applyTo(p));
  }

  /// HU-17: a corrected tag.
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
    await _make(photo, TagChange.rename(photo.id, event.from, tag), emit);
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
    await _make(photo, TagChange.add(photo.id, tag), emit);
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
    await _make(
      photo,
      TagChange.remove(photo.id, tag),
      emit,
      removed: RemovedTag(photoId: photo.id, tag: tag, index: index),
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
    await _make(
      photo,
      TagChange.add(photo.id, event.tag, index: event.index),
      emit,
    );
  }

  /// Shows [change] at once, keeps it in the queue of the device and starts
  /// saving it. Only a queue that cannot be written undoes it: then nothing
  /// would keep it.
  Future<void> _make(
    ReviewPhoto photo,
    TagChange change,
    Emitter<TagReviewState> emit, {
    RemovedTag? removed,
  }) async {
    _account.putIfAbsent(photo.id, () => photo);
    _change(photo.id, change.applyTo, emit, removed: removed);
    try {
      await _changes.queue(change);
    } catch (e, stack) {
      addError(e, stack);
      _change(
        photo.id,
        (p) => p.withTagsOf(photo),
        emit,
        failure: const TagChangeFailure(message: saveErrorMessage),
      );
      return;
    }
    unawaited(_changes());
  }

  /// A pass over the queue ended.
  Future<void> _onChangesSaved(
    TagChangesSaved event,
    Emitter<TagReviewState> emit,
  ) async {
    final result = event.result;
    for (final (change, name) in result.saved) {
      final account = _account[change.photoId];
      if (account != null) {
        _account[change.photoId] = change.applyTo(account, name: name);
      }
      // The account may write it a bit differently.
      if (change.kind != TagChangeKind.remove && name != change.result) {
        _change(
          change.photoId,
          (p) => p.withTagRenamed(change.result, name),
          emit,
        );
      }
    }
    if (result.rejected.isNotEmpty) {
      final waiting = result.left;
      for (final photoId in {
        for (final r in result.rejected) r.change.photoId,
      }) {
        final account = _account[photoId];
        if (account == null) continue;
        // What the account has, with what still waits for that photo.
        _change(photoId, (_) => _withChangesOf(account, waiting), emit);
      }
      final first = result.rejected.first.error;
      if (first is! AppException || first.technical) {
        addError(first, StackTrace.current);
      }
      emit(
        state.copyWith(
          tagFailure: TagChangeFailure(
            message: first is AppException && !first.technical
                ? first.message
                : saveErrorMessage,
          ),
        ),
      );
    }
    emit(
      state.copyWith(
        unsaved: {for (final change in result.left) change.photoId},
      ),
    );
  }

  /// HU-19: the changes go up first (CA2) and then the photos the review
  /// showed are reviewed, and the screen goes back to Recuerdos, whose notice
  /// goes away (HU-14, CA4). If the changes cannot go up, nothing is marked
  /// and the person is told (CA4): the changes stay on screen and in the
  /// queue.
  Future<void> _onConfirmed(
    ReviewConfirmed event,
    Emitter<TagReviewState> emit,
  ) async {
    if (state.confirmStatus != ReviewConfirmStatus.idle) return;
    emit(state.copyWith(confirmStatus: ReviewConfirmStatus.confirming));
    try {
      final saved = await _changes();
      if (!saved.allSaved) {
        emit(
          state.copyWith(
            confirmStatus: ReviewConfirmStatus.idle,
            confirmError: unsavedConfirmMessage,
          ),
        );
        return;
      }
      await _confirmReview(upTo: _upTo);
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
