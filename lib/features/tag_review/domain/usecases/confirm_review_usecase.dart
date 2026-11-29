import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// «Confirmar todo y salir» (HU-19): the photos waiting for review are
/// reviewed, so the notice of Recuerdos goes away until new photos are
/// analyzed (HU-14, CA4).
class ConfirmReviewUseCase {
  final TagReviewRepository _photos = sl();

  Future<int> call() {
    return _photos.confirmReview();
  }
}
