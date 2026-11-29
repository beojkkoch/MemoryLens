import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';

abstract class CameraPermissionRepository {
  /// Current permission, without showing any device dialog.
  Future<CameraPermissionStatus> check();

  /// Asks the device for the permission. It shows the system dialog unless
  /// the answer is already known.
  Future<CameraPermissionStatus> request();

  /// Opens the settings page of the app.
  Future<void> openSettings();
}
