/// Where the device permission to use the camera stands.
enum CameraPermissionStatus {
  /// The device lets the app use the camera.
  granted,

  /// Not allowed, but the person can still be asked again.
  denied,

  /// Not allowed and the device will not ask again: only the system settings
  /// can change it.
  blocked,
}
