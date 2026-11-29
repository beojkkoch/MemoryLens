import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// «Confirmar todo y salir» (HU-19): the photos waiting for review are
/// reviewed, so the notice of Recuerdos goes away until new photos are
/// analyzed (HU-14, CA4).
class ConfirmReviewUseCase {
  final TagReviewRepository _photos = sl();

  /// Only the ones analyzed up to [upTo], the newest the review showed: a
  /// photo analyzed while the person reviewed was never seen, and keeps
  /// waiting (CA6).
  Future<int> call({DateTime? upTo}) {
    return _photos.confirmReview(upTo: upTo);
  }
}
