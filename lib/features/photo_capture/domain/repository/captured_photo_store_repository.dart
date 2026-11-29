import 'dart:typed_data';

/// The files of the photos taken with the camera, while they wait to be
/// uploaded.
abstract class CapturedPhotoStoreRepository {
  /// Copies the photo the camera left in a temporary file to a place the
  /// system does not clean, and returns the new path.
  Future<String> keep(String temporaryPath);

  /// The JPEG copy that gets uploaded, the same size as the ones of the
  /// gallery import. Null when the file is gone.
  Future<Uint8List?> readImage(String path);

  /// The small JPEG for the grid. Null when the file is gone.
  Future<Uint8List?> readThumbnail(String path);

  /// Removes the copy once the photo is uploaded.
  Future<void> delete(String path);
}
