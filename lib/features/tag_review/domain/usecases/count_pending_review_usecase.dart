import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// How many analyzed photos wait for the review of their tags (HU-16, CA1).
class CountPendingReviewUseCase {
  final TagReviewRepository _photos = sl();

  Future<int> call() {
    return _photos.countPending();
  }
}
