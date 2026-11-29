import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';

/// The changes of tags not saved in the account yet (HU-19). It is kept on
/// the device, so a lost connection or a closed app loses none of them.
abstract class TagChangeQueueRepository {
  /// The changes of the signed in person, in the order they were made.
  Future<List<TagChange>> pending();

  Future<void> add(TagChange change);

  /// Puts [change] in the place of the one with its id.
  Future<void> update(TagChange change);

  Future<void> remove(Iterable<String> ids);
}
