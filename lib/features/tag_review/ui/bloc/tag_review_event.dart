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

/// The person confirmed the new text of a tag, with Enter or by leaving the
/// field (HU-17, CA2). Also sent by «Reintentar» after a failed save.
class TagRenamed extends TagReviewEvent {
  final String photoId;
  final String from;
  final String text;

  TagRenamed(this.photoId, this.from, this.text);

  @override
  String toString() {
    return 'TagRenamed($photoId, $from -> $text)';
  }
}
