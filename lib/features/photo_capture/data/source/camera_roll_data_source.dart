import 'package:flutter/foundation.dart';
import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:photo_manager/photo_manager.dart';

/// Adds the photos of the camera to the gallery of the device with
/// photo_manager. It only adds: it never edits, moves or deletes a photo.
///
/// On Android 10 and above the app can add its own photos without asking. On
/// iOS it asks for the «add only» access, which does not let it read the
/// gallery.
class CameraRollDataSource {
  static const _noAccessMessage =
      'Memory Lens no puede guardar fotos en tu galería.';

  Future<String> save({
    required String filePath,
    required DateTime takenAt,
  }) async {
    try {
      if (kIsWeb) throw const AppException(_noAccessMessage);
      if (defaultTargetPlatform == TargetPlatform.iOS) await _ensureAddAccess();
      final asset = await PhotoManager.editor.saveImageWithPath(
        filePath,
        title: fileName(takenAt),
        creationDate: takenAt,
      );
      return asset.id;
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  Future<void> _ensureAddAccess() async {
    final state = await PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        iosAccessLevel: IosAccessLevel.addOnly,
      ),
    );
    if (!state.hasAccess) throw const AppException(_noAccessMessage);
  }

  /// Like the camera of the phone names them: `MemoryLens_20261129_143005.jpg`.
  static String fileName(DateTime takenAt) {
    String two(int n) => n.toString().padLeft(2, '0');
    final date = '${takenAt.year}${two(takenAt.month)}${two(takenAt.day)}';
    final time =
        '${two(takenAt.hour)}${two(takenAt.minute)}${two(takenAt.second)}';
    return 'MemoryLens_${date}_$time.jpg';
  }
}
