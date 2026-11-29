import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:memorylens/features/photo_capture/data/source/file_remover.dart';
import 'package:path_provider/path_provider.dart';

/// The files of the photos of the camera while they wait to be uploaded.
///
/// The camera leaves each photo in a temporary folder the system may empty,
/// so a copy is kept in the support folder of the app until it is uploaded.
class CapturedPhotoFileDataSource {
  /// Shortest side of the copy that gets uploaded. A 4:3 photo ends up with
  /// 2560 px on its longest side, like the gallery import.
  static const imageShortSide = 1920;
  static const imageQuality = 85;

  /// Shortest side of the thumbnail: 400 px on the longest side for a 4:3
  /// photo, like the gallery import.
  static const thumbnailShortSide = 300;
  static const thumbnailQuality = 75;

  Future<String> keep(String temporaryPath) async {
    try {
      final folder = await getApplicationSupportDirectory();
      final path =
          '${folder.path}/captura_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await XFile(temporaryPath).saveTo(path);
      await removeFile(temporaryPath);
      return path;
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  Future<Uint8List?> readImage(String path) {
    return _read(path, imageShortSide, imageQuality);
  }

  Future<Uint8List?> readThumbnail(String path) {
    return _read(path, thumbnailShortSide, thumbnailQuality);
  }

  /// Null when the file is gone. The photo is turned as the camera saw it,
  /// and never made bigger than it is.
  Future<Uint8List?> _read(String path, int shortSide, int quality) async {
    try {
      await XFile(path).length();
    } catch (_) {
      return null;
    }
    try {
      return await FlutterImageCompress.compressWithFile(
        path,
        minWidth: shortSide,
        minHeight: shortSide,
        quality: quality,
      );
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  Future<void> delete(String path) async {
    try {
      await removeFile(path);
    } catch (_) {
      // The photo is already uploaded: a file left behind is not worth a
      // failure.
    }
  }
}
