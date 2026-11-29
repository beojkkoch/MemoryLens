import 'package:memorylens/features/tag_review/domain/usecases/save_tag_changes_usecase.dart';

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
/// field (HU-17, CA2).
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

/// The person confirmed a new tag for a photo, with Enter or by leaving the
/// field (HU-18, CA2).
class TagAdded extends TagReviewEvent {
  final String photoId;
  final String text;

  TagAdded(this.photoId, this.text);

  @override
  String toString() {
    return 'TagAdded($photoId, $text)';
  }
}

/// The person pressed the «x» of a tag (HU-18, CA5).
class TagRemoved extends TagReviewEvent {
  final String photoId;
  final String tag;

  TagRemoved(this.photoId, this.tag);

  @override
  String toString() {
    return 'TagRemoved($photoId, $tag)';
  }
}

/// The person pressed «Deshacer» after removing a tag (HU-18, CA6). [index]
/// is where it was among the tags of the photo.
class TagRemovalUndone extends TagReviewEvent {
  final String photoId;
  final String tag;
  final int index;

  TagRemovalUndone(this.photoId, this.tag, this.index);

  @override
  String toString() {
    return 'TagRemovalUndone($photoId, $tag, $index)';
  }
}

/// The person pressed «Confirmar todo y salir» (HU-19).
class ReviewConfirmed extends TagReviewEvent {
  @override
  String toString() {
    return 'ReviewConfirmed()';
  }
}

/// A pass over the queue of changes ended (HU-19): some were saved, some may
/// have been dropped, and the rest still wait.
class TagChangesSaved extends TagReviewEvent {
  final TagSaveResult result;

  TagChangesSaved(this.result);

  @override
  String toString() {
    return 'TagChangesSaved(saved: ${result.saved.length}, '
        'rejected: ${result.rejected.length}, left: ${result.left.length})';
  }
}
