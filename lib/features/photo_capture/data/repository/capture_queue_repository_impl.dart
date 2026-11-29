import 'package:memorylens/features/photo_capture/data/source/capture_queue_data_source.dart';
import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';
import 'package:memorylens/features/photo_capture/domain/repository/capture_queue_repository.dart';
import 'package:memorylens/injection_container.dart';

class CaptureQueueRepositoryImpl implements CaptureQueueRepository {
  final CaptureQueueDataSource _dataSource = sl();

  @override
  Future<List<CapturedPhoto>> pending() {
    return _dataSource.pending();
  }

  @override
  Future<void> add(CapturedPhoto photo) {
    return _dataSource.add(photo);
  }

  @override
  Future<void> remove(String assetId) {
    return _dataSource.remove(assetId);
  }
}
