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

class CameraState {
  final CameraAccess access;

  /// Friendly text when something failed, like opening the settings.
  final String? errorMessage;

  const CameraState({this.access = CameraAccess.requesting, this.errorMessage});

  /// [errorMessage] is cleared unless it is passed again.
  CameraState copyWith({CameraAccess? access, String? errorMessage}) {
    return CameraState(
      access: access ?? this.access,
      errorMessage: errorMessage,
    );
  }

  @override
  String toString() {
    return 'CameraState(access: ${access.name}, errorMessage: $errorMessage)';
  }
}
