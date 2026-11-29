import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_list.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/injection_container.dart';

/// Loads the photos the AI just analyzed with their tags, for the person to
/// check them (HU-16).
class TagReviewBloc extends Bloc<TagReviewEvent, TagReviewState> {
  final CountPendingReviewUseCase _countPending = sl();
  final GetPendingReviewUseCase _getPending = sl();

  TagReviewBloc() : super(const TagReviewState()) {
    on<TagReviewStarted>(_onStarted);
    on<MoreReviewPhotosRequested>(_onMoreRequested);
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

  bool _isConnectionProblem(Object error) {
    return error is AppException &&
        (error.kind == AppErrorKind.network ||
            error.kind == AppErrorKind.timeout);
  }
}
