import 'package:flutter/foundation.dart';
import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:permission_handler/permission_handler.dart';

/// Reads and asks for the camera permission through permission_handler.
///
/// It avoids dart:io so the app still builds for web, where a friendly
/// message is shown instead.
class CameraPermissionDataSource {
  static const _unsupportedMessage =
      'La cámara solo está disponible en la app móvil.';

  Future<CameraPermissionStatus> check() async {
    try {
      _ensureSupported();
      return toDomain(await Permission.camera.status);
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  /// On Android only the result of a request can say "blocked", so the
  /// camera screen always asks through here when it opens.
  Future<CameraPermissionStatus> request() async {
    try {
      _ensureSupported();
      return toDomain(await Permission.camera.request());
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  Future<void> openSettings() async {
    try {
      await openAppSettings();
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  void _ensureSupported() {
    if (kIsWeb) throw const AppException(_unsupportedMessage);
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return;
      default:
        throw const AppException(_unsupportedMessage);
    }
  }

  /// "Restricted" (parental controls) cannot be fixed in the app settings, so
  /// it is a plain denial.
  static CameraPermissionStatus toDomain(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
      case PermissionStatus.limited:
        return CameraPermissionStatus.granted;
      case PermissionStatus.permanentlyDenied:
        return CameraPermissionStatus.blocked;
      case PermissionStatus.denied:
      case PermissionStatus.restricted:
      case PermissionStatus.provisional:
        return CameraPermissionStatus.denied;
    }
  }
}
