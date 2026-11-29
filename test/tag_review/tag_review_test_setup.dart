import 'package:memorylens/features/tag_review/domain/repository/tag_change_queue_repository.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/features/tag_review/domain/usecases/confirm_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/save_tag_changes_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_tag_change_queue_repository.dart';

/// Registers the review of tags with [photos] as the account and an empty
/// queue of changes on the device, the way main does with the real ones.
/// Call it after `sl.reset()`. Returns the queue.
FakeTagChangeQueueRepository registerTagReview(TagReviewRepository photos) {
  final queue = FakeTagChangeQueueRepository();
  sl.registerSingleton<TagReviewRepository>(photos);
  sl.registerSingleton<TagChangeQueueRepository>(queue);
  sl.registerLazySingleton(() => CountPendingReviewUseCase());
  sl.registerLazySingleton(() => GetPendingReviewUseCase());
  sl.registerLazySingleton(() => ConfirmReviewUseCase());
  sl.registerLazySingleton(() => SaveTagChangesUseCase());
  sl.registerFactory(() => TagReviewBloc());
  return queue;
}
