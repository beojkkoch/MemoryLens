import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/camera_access/domain/repository/camera_permission_repository.dart';

/// Answers like the device would, without any system dialog.
class FakeCameraPermissionRepository implements CameraPermissionRepository {
  /// What [check] answers.
  CameraPermissionStatus checkResult = CameraPermissionStatus.denied;

  /// What [request] answers.
  CameraPermissionStatus requestResult = CameraPermissionStatus.granted;

  /// Thrown by every call when set.
  Object? error;

  int checkCalls = 0;
  int requestCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<CameraPermissionStatus> check() async {
    checkCalls++;
    if (error != null) throw error!;
    return checkResult;
  }

  @override
  Future<CameraPermissionStatus> request() async {
    requestCalls++;
    if (error != null) throw error!;
    return requestResult;
  }

  @override
  Future<void> openSettings() async {
    openSettingsCalls++;
    if (error != null) throw error!;
  }
}
