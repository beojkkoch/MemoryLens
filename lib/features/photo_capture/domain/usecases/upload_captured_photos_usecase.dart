import 'package:memorylens/features/gallery_import/domain/entities/device_gallery_photo.dart';
import 'package:memorylens/features/gallery_import/domain/entities/photo_origin.dart';
import 'package:memorylens/features/gallery_import/domain/repository/photo_import_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/capture_queue_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/captured_photo_store_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Uploads the photos of the queue to Memory Lens with their date (HU-33
/// CA1), with the same storage and the same row in `foto` as the gallery
/// import. The paths and the row only depend on the id of the photo, so if
/// the gallery import found it first nothing is duplicated (CA5).
class UploadCapturedPhotosUseCase {
  final CaptureQueueRepository _queue = sl();
  final CapturedPhotoStoreRepository _files = sl();
  final PhotoImportRepository _photos = sl();

  /// Returns how many photos were uploaded. A failure stops the run and is
  /// thrown: the photo that failed and the rest stay in the queue for the
  /// next run (CA3).
  Future<int> call() async {
    var uploaded = 0;
    for (final photo in await _queue.pending()) {
      final image = await _files.readImage(photo.filePath);
      final thumbnail = await _files.readThumbnail(photo.filePath);
      if (image == null || thumbnail == null) {
        // The copy is gone. If the photo is in the gallery, the gallery
        // import will still bring it in (HU-11).
        await _queue.remove(photo.assetId);
        continue;
      }
      final stored = await _photos.upload(
        assetId: photo.assetId,
        image: image,
        thumbnail: thumbnail,
      );
      await _photos.register(
        photo: DeviceGalleryPhoto(
          assetId: photo.assetId,
          takenAt: photo.takenAt,
        ),
        stored: stored,
        origin: PhotoOrigin.camera,
      );
      await _queue.remove(photo.assetId);
      await _files.delete(photo.filePath);
      uploaded++;
    }
    return uploaded;
  }
}
