import 'package:memorylens/features/camera_access/domain/repository/camera_permission_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Takes the person to the system settings of the app, where a blocked
/// camera permission can be turned on.
class OpenCameraSettingsUseCase {
  final CameraPermissionRepository _permission = sl();

  Future<void> call() {
    return _permission.openSettings();
  }
}
