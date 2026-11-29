import 'package:memorylens/features/camera_access/data/source/camera_permission_data_source.dart';
import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/camera_access/domain/repository/camera_permission_repository.dart';
import 'package:memorylens/injection_container.dart';

class CameraPermissionRepositoryImpl implements CameraPermissionRepository {
  final CameraPermissionDataSource _dataSource = sl();

  @override
  Future<CameraPermissionStatus> check() {
    return _dataSource.check();
  }

  @override
  Future<CameraPermissionStatus> request() {
    return _dataSource.request();
  }

  @override
  Future<void> openSettings() {
    return _dataSource.openSettings();
  }
}
