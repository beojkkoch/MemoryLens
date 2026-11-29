import 'package:memorylens/features/photo_capture/data/source/camera_roll_data_source.dart';
import 'package:memorylens/features/photo_capture/domain/repository/camera_roll_repository.dart';
import 'package:memorylens/injection_container.dart';

class CameraRollRepositoryImpl implements CameraRollRepository {
  final CameraRollDataSource _dataSource = sl();

  @override
  Future<String> save({required String filePath, required DateTime takenAt}) {
    return _dataSource.save(filePath: filePath, takenAt: takenAt);
  }
}
