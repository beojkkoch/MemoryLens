import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';
import 'package:memorylens/features/photo_capture/domain/repository/camera_roll_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/capture_queue_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/captured_photo_store_repository.dart';
import 'package:memorylens/injection_container.dart';
import 'package:uuid/uuid.dart';

/// Keeps a photo just taken with the camera (HU-33 CA1): it goes to the
/// gallery of the device and to the queue of photos to upload. It needs no
/// connection, so the photo is never lost (CA3).
class SaveCapturedPhotoUseCase {
  final CapturedPhotoStoreRepository _files = sl();
  final CameraRollRepository _gallery = sl();
  final CaptureQueueRepository _queue = sl();

  /// If the gallery does not take the photo (the person said no on iOS, an
  /// old Android), it is still uploaded to Memory Lens with an id of its own.
  /// Only a failure keeping the file or adding it to the queue is thrown.
  Future<CapturedPhoto> call({
    required String temporaryPath,
    required DateTime takenAt,
  }) async {
    final path = await _files.keep(temporaryPath);
    String assetId;
    try {
      assetId = await _gallery.save(filePath: path, takenAt: takenAt);
    } catch (_) {
      assetId = '${CapturedPhoto.ownIdPrefix}${const Uuid().v4()}';
    }
    final photo = CapturedPhoto(
      assetId: assetId,
      filePath: path,
      takenAt: takenAt,
    );
    try {
      await _queue.add(photo);
    } catch (_) {
      // The copy would never be uploaded. A photo in the gallery is not
      // lost: the gallery import brings it in later (HU-11).
      if (photo.inGallery) await _files.delete(path);
      rethrow;
    }
    return photo;
  }
}
