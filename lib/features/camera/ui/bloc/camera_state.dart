/// Where the camera screen stands with the permission.
enum CameraAccess {
  /// The device is being asked (or its dialog is open).
  requesting,

  /// The camera can be used: the preview shows.
  granted,

  /// The person said no, but can be asked again.
  denied,

  /// The device will not ask again: only the settings can turn it on.
  blocked,
}

/// Which camera the preview uses. The back one by default (HU-31 CA3).
enum CameraLens { back, front }

class CameraState {
  final CameraAccess access;
  final CameraLens lens;

  /// Friendly text when something failed, like opening the settings.
  final String? errorMessage;

  /// Temporary file of the last photo taken, before it is saved (HU-33).
  final String? lastPhotoPath;

  /// Photos taken in this camera session that made it to the gallery and to
  /// the queue of photos to upload (HU-33).
  final int savedPhotos;

  /// Goes up with every message for the person (a failed capture, a photo
  /// that could not be saved), so the screen shows each one even when the
  /// text repeats (HU-32 CA4).
  final int noticeCount;

  const CameraState({
    this.access = CameraAccess.requesting,
    this.lens = CameraLens.back,
    this.errorMessage,
    this.lastPhotoPath,
    this.savedPhotos = 0,
    this.noticeCount = 0,
  });

  /// [errorMessage] is cleared unless it is passed again.
  CameraState copyWith({
    CameraAccess? access,
    CameraLens? lens,
    String? errorMessage,
    String? lastPhotoPath,
    int? savedPhotos,
    int? noticeCount,
  }) {
    return CameraState(
      access: access ?? this.access,
      lens: lens ?? this.lens,
      errorMessage: errorMessage,
      lastPhotoPath: lastPhotoPath ?? this.lastPhotoPath,
      savedPhotos: savedPhotos ?? this.savedPhotos,
      noticeCount: noticeCount ?? this.noticeCount,
    );
  }

  @override
  String toString() {
    return 'CameraState(access: ${access.name}, lens: ${lens.name}, '
        'errorMessage: $errorMessage, lastPhotoPath: $lastPhotoPath, '
        'savedPhotos: $savedPhotos, noticeCount: $noticeCount)';
  }
}
