import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/error_handling/domain/usecases/report_error_usecase.dart';
import 'package:memorylens/features/gallery_import/domain/entities/device_gallery_photo.dart';
import 'package:memorylens/features/gallery_import/domain/entities/photo_origin.dart';
import 'package:memorylens/features/gallery_import/domain/repository/photo_import_repository.dart';
import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';
import 'package:memorylens/features/photo_capture/domain/repository/capture_queue_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/captured_photo_store_repository.dart';
import 'package:memorylens/injection_container.dart';

/// Uploads the photos of the queue to Memory Lens with their date (HU-33
/// CA1), with the same storage and the same row in `foto` as the gallery
/// import. The paths and the row only depend on the id of the photo, so if
/// the gallery import found it first nothing is duplicated (CA5).
class UploadCapturedPhotosUseCase {
  /// Where a photo that could not be uploaded is said to fail in the team
  /// log, since no screen is behind it.
  static const logScreen = 'segundo plano';

  final CaptureQueueRepository _queue = sl();
  final CapturedPhotoStoreRepository _files = sl();
  final PhotoImportRepository _photos = sl();

  // Looked up when used, so building it needs nothing.
  ReportErrorUseCase get _report => sl();

  /// Returns how many photos were uploaded.
  ///
  /// A lost connection stops the run and is thrown: every other photo would
  /// fail the same way, and they all stay in the queue (CA3). Any other
  /// failure belongs to that photo: the team hears about it, the photo stays
  /// in the queue for the next run, and the ones after it still go up, so one
  /// photo that cannot be uploaded never holds back the rest.
  Future<int> call() async {
    var uploaded = 0;
    for (final photo in await _queue.pending()) {
      try {
        if (await _upload(photo)) uploaded++;
      } catch (e, stack) {
        if (_isConnectionProblem(e)) rethrow;
        await _report(
          screen: logScreen,
          action: 'UploadCapturedPhotos',
          error: e,
          stackTrace: stack,
        );
      }
    }
    return uploaded;
  }

  /// False when the copy of the photo is gone and there is nothing to send.
  Future<bool> _upload(CapturedPhoto photo) async {
    final image = await _files.readImage(photo.filePath);
    final thumbnail = await _files.readThumbnail(photo.filePath);
    if (image == null || thumbnail == null) {
      // If the photo is in the gallery, the gallery import will still bring
      // it in (HU-11).
      await _queue.remove(photo.assetId);
      return false;
    }
    final stored = await _photos.upload(
      assetId: photo.assetId,
      image: image,
      thumbnail: thumbnail,
    );
    await _photos.register(
      photo: DeviceGalleryPhoto(assetId: photo.assetId, takenAt: photo.takenAt),
      stored: stored,
      origin: PhotoOrigin.camera,
    );
    await _queue.remove(photo.assetId);
    await _files.delete(photo.filePath);
    return true;
  }

  bool _isConnectionProblem(Object error) {
    return error is AppException &&
        (error.kind == AppErrorKind.network ||
            error.kind == AppErrorKind.timeout);
  }
}
