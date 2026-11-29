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

  /// Temporary file of the last photo taken. HU-33 saves and uploads it.
  final String? lastPhotoPath;

  /// Goes up with every failed capture, so the screen tells each one apart
  /// even when the message is the same (HU-32 CA4).
  final int captureFailures;

  const CameraState({
    this.access = CameraAccess.requesting,
    this.lens = CameraLens.back,
    this.errorMessage,
    this.lastPhotoPath,
    this.captureFailures = 0,
  });

  /// [errorMessage] is cleared unless it is passed again.
  CameraState copyWith({
    CameraAccess? access,
    CameraLens? lens,
    String? errorMessage,
    String? lastPhotoPath,
    int? captureFailures,
  }) {
    return CameraState(
      access: access ?? this.access,
      lens: lens ?? this.lens,
      errorMessage: errorMessage,
      lastPhotoPath: lastPhotoPath ?? this.lastPhotoPath,
      captureFailures: captureFailures ?? this.captureFailures,
    );
  }

  @override
  String toString() {
    return 'CameraState(access: ${access.name}, lens: ${lens.name}, '
        'errorMessage: $errorMessage, lastPhotoPath: $lastPhotoPath, '
        'captureFailures: $captureFailures)';
  }
}
