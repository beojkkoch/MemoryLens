import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:uuid/uuid.dart';

enum TagChangeKind { rename, add, remove }

/// A change of a tag the person made in the review (HU-17, HU-18), waiting
/// in the queue of the device until the account has it (HU-19, CA4 and CA7).
class TagChange {
  final String id;
  final String photoId;
  final TagChangeKind kind;

  /// The tag renamed, added or removed, as it was on the screen.
  final String tag;

  /// What a renamed tag is now.
  final String? newTag;

  /// Where a removed tag that came back with «Deshacer» goes on the screen.
  final int? index;

  /// Times the account failed on it for a reason other than the connection.
  final int attempts;

  const TagChange._({
    required this.id,
    required this.photoId,
    required this.kind,
    required this.tag,
    this.newTag,
    this.index,
  }) : attempts = 0;

  factory TagChange.rename(String photoId, String from, String to) {
    return TagChange._(
      id: const Uuid().v4(),
      photoId: photoId,
      kind: TagChangeKind.rename,
      tag: from,
      newTag: to,
    );
  }

  factory TagChange.add(String photoId, String tag, {int? index}) {
    return TagChange._(
      id: const Uuid().v4(),
      photoId: photoId,
      kind: TagChangeKind.add,
      tag: tag,
      index: index,
    );
  }

  factory TagChange.remove(String photoId, String tag) {
    return TagChange._(
      id: const Uuid().v4(),
      photoId: photoId,
      kind: TagChangeKind.remove,
      tag: tag,
    );
  }

  /// As the queue keeps it.
  const TagChange.saved({
    required this.id,
    required this.photoId,
    required this.kind,
    required this.tag,
    this.newTag,
    this.index,
    this.attempts = 0,
  });

  /// The tag as it shows after the change: the new name of a rename, or the
  /// tag added.
  String get result => newTag ?? tag;

  /// [photo] with this change on it, with [name] in place of [result] when
  /// the account wrote it differently.
  ReviewPhoto applyTo(ReviewPhoto photo, {String? name}) {
    final shown = name ?? result;
    switch (kind) {
      case TagChangeKind.rename:
        return photo.withTagRenamed(tag, shown);
      case TagChangeKind.add:
        if (photo.hasTag(shown)) return photo;
        final at = index;
        return at == null
            ? photo.withTagAdded(shown)
            : photo.withTagRestored(shown, at);
      case TagChangeKind.remove:
        return photo.withTagRemoved(tag);
    }
  }

  TagChange withAttempt() {
    return TagChange.saved(
      id: id,
      photoId: photoId,
      kind: kind,
      tag: tag,
      newTag: newTag,
      index: index,
      attempts: attempts + 1,
    );
  }

  @override
  String toString() =>
      'TagChange(${kind.name} $photoId: $tag${newTag == null ? '' : ' → $newTag'})';
}
