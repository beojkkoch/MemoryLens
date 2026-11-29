import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/camera_access/domain/repository/camera_permission_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Reads the current camera permission without asking for it.
class CheckCameraAccessUseCase {
  final CameraPermissionRepository _permission = sl();

  Future<CameraPermissionStatus> call() {
    return _permission.check();
  }
}
