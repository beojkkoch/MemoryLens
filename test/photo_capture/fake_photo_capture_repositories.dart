import 'dart:typed_data';

import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';
import 'package:memorylens/features/photo_capture/domain/repository/camera_roll_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/capture_queue_repository.dart';
import 'package:memorylens/features/photo_capture/domain/repository/captured_photo_store_repository.dart';

/// Behaves like the gallery of the device when the app adds a photo.
class FakeCameraRollRepository implements CameraRollRepository {
  /// Every photo added, by its path.
  final List<String> savedPaths = [];

  /// The date each photo was saved with, by its id.
  final Map<String, DateTime> dates = {};

  /// Thrown by [save] when set, like iOS without the «add only» access.
  Object? error;

  @override
  Future<String> save({
    required String filePath,
    required DateTime takenAt,
  }) async {
    if (error != null) throw error!;
    savedPaths.add(filePath);
    final id = 'g${savedPaths.length}';
    dates[id] = takenAt;
    return id;
  }
}

/// Keeps the files of the photos in memory.
class FakeCapturedPhotoStoreRepository implements CapturedPhotoStoreRepository {
  /// The files there now.
  final Set<String> files = {};

  final List<String> deleted = [];

  /// Thrown by [keep] when set.
  Object? keepError;

  @override
  Future<String> keep(String temporaryPath) async {
    if (keepError != null) throw keepError!;
    final path = 'kept/${temporaryPath.split('/').last}';
    files.add(path);
    return path;
  }

  @override
  Future<Uint8List?> readImage(String path) async {
    return files.contains(path) ? Uint8List.fromList([1, 2, 3]) : null;
  }

  @override
  Future<Uint8List?> readThumbnail(String path) async {
    return files.contains(path) ? Uint8List.fromList([4]) : null;
  }

  @override
  Future<void> delete(String path) async {
    files.remove(path);
    deleted.add(path);
  }
}

/// The queue kept on the device, in memory.
class FakeCaptureQueueRepository implements CaptureQueueRepository {
  final List<CapturedPhoto> photos = [];

  /// Thrown by [add] when set.
  Object? addError;

  @override
  Future<List<CapturedPhoto>> pending() async {
    return [...photos];
  }

  @override
  Future<void> add(CapturedPhoto photo) async {
    if (addError != null) throw addError!;
    photos.removeWhere((queued) => queued.assetId == photo.assetId);
    photos.add(photo);
  }

  @override
  Future<void> remove(String assetId) async {
    photos.removeWhere((queued) => queued.assetId == assetId);
  }
}
