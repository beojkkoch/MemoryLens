import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/camera_access/data/source/camera_permission_data_source.dart';
import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  group('toDomain', () {
    test('granted lets the app use the camera', () {
      expect(
        CameraPermissionDataSource.toDomain(PermissionStatus.granted),
        CameraPermissionStatus.granted,
      );
    });

    test('permanently denied is blocked, only the settings can fix it', () {
      expect(
        CameraPermissionDataSource.toDomain(PermissionStatus.permanentlyDenied),
        CameraPermissionStatus.blocked,
      );
    });

    test('denied, restricted and provisional are plain denials', () {
      for (final status in [
        PermissionStatus.denied,
        PermissionStatus.restricted,
        PermissionStatus.provisional,
      ]) {
        expect(
          CameraPermissionDataSource.toDomain(status),
          CameraPermissionStatus.denied,
          reason: status.name,
        );
      }
    });
  });
}
