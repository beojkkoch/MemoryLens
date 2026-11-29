import 'package:memorylens/features/tag_review/data/source/tag_change_queue_data_source.dart';
import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_change_queue_repository.dart';
import 'package:memorylens/injection_container.dart';

class TagChangeQueueRepositoryImpl implements TagChangeQueueRepository {
  final TagChangeQueueDataSource _dataSource = sl();

  @override
  Future<List<TagChange>> pending() {
    return _dataSource.pending();
  }

  @override
  Future<void> add(TagChange change) {
    return _dataSource.add(change);
  }

  @override
  Future<void> update(TagChange change) {
    return _dataSource.update(change);
  }

  @override
  Future<void> remove(Iterable<String> ids) {
    return _dataSource.remove(ids);
  }
}
