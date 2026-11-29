import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';

/// The photos taken with the camera that are not uploaded yet (HU-33 CA3).
/// It is kept on the device, so closing the app or losing the connection
/// loses none of them.
abstract class CaptureQueueRepository {
  /// The photos of the signed in person still waiting, oldest first.
  Future<List<CapturedPhoto>> pending();

  Future<void> add(CapturedPhoto photo);

  /// Takes the photo out of the queue, once it is uploaded.
  Future<void> remove(String assetId);
}
