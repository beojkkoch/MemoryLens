import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/injection_container.dart';

import '../tag_review/fake_tag_review_repository.dart';

/// Recuerdos counts the photos waiting for review for its notice (HU-14).
/// With nothing set, none waits.
FakeTagReviewRepository registerPendingReviewFake() {
  final review = FakeTagReviewRepository()..pendingCount = () => 0;
  sl.registerSingleton<TagReviewRepository>(review);
  sl.registerLazySingleton(() => CountPendingReviewUseCase());
  return review;
}
