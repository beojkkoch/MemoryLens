import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_change_queue_repository.dart';

/// Keeps the queue of changes of tags in memory, like the device would.
class FakeTagChangeQueueRepository implements TagChangeQueueRepository {
  final List<TagChange> changes = [];

  /// Thrown by every method when set, like a device that cannot write.
  Object? error;

  @override
  Future<List<TagChange>> pending() async {
    if (error != null) throw error!;
    return [...changes];
  }

  @override
  Future<void> add(TagChange change) async {
    if (error != null) throw error!;
    changes.add(change);
  }

  @override
  Future<void> update(TagChange change) async {
    if (error != null) throw error!;
    final index = changes.indexWhere((c) => c.id == change.id);
    if (index >= 0) changes[index] = change;
  }

  @override
  Future<void> remove(Iterable<String> ids) async {
    if (error != null) throw error!;
    final gone = ids.toSet();
    changes.removeWhere((c) => gone.contains(c.id));
  }
}
