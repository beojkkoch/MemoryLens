/// Something the review of the tags asks the TagReviewBloc to do.
abstract class TagReviewEvent {}

/// The review opened, or the person pressed «Reintentar».
class TagReviewStarted extends TagReviewEvent {
  @override
  String toString() {
    return 'TagReviewStarted()';
  }
}

/// The person scrolled close to the end of the list.
class MoreReviewPhotosRequested extends TagReviewEvent {
  @override
  String toString() {
    return 'MoreReviewPhotosRequested()';
  }
}
