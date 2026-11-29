import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/camera_access/domain/repository/camera_permission_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Asks the device for the camera. The first time it shows the system dialog;
/// once the answer is known it only returns it.
class RequestCameraAccessUseCase {
  final CameraPermissionRepository _permission = sl();

  Future<CameraPermissionStatus> call() {
    return _permission.request();
  }
}
