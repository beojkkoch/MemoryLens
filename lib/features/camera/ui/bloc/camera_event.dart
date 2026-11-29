/// Something the camera screen asks the CameraBloc to do.
abstract class CameraEvent {}

/// The camera screen opened: the permission is asked for (HU-31 CA2).
class CameraStarted extends CameraEvent {
  @override
  String toString() {
    return 'CameraStarted()';
  }
}

/// The person pressed «Permitir cámara» after a plain denial.
class CameraAccessRetried extends CameraEvent {
  @override
  String toString() {
    return 'CameraAccessRetried()';
  }
}

/// The person pressed «Abrir ajustes».
class CameraSettingsRequested extends CameraEvent {
  @override
  String toString() {
    return 'CameraSettingsRequested()';
  }
}

/// The app came back to the foreground, maybe from the system settings.
class CameraResumed extends CameraEvent {
  @override
  String toString() {
    return 'CameraResumed()';
  }
}

/// The person pressed the button that swaps the back and front cameras.
class CameraLensSwitched extends CameraEvent {
  @override
  String toString() {
    return 'CameraLensSwitched()';
  }
}

/// The shutter took a photo, saved at [path] in a temporary file (HU-32).
class CameraPhotoCaptured extends CameraEvent {
  final String path;

  /// When the shutter was pressed.
  final DateTime takenAt;

  CameraPhotoCaptured(this.path, {DateTime? takenAt})
    : takenAt = takenAt ?? DateTime.now();

  @override
  String toString() {
    return 'CameraPhotoCaptured($path)';
  }
}

/// The shutter was pressed but the camera could not take the photo.
class CameraCaptureFailed extends CameraEvent {
  final Object error;
  final StackTrace stackTrace;

  CameraCaptureFailed(this.error, this.stackTrace);

  @override
  String toString() {
    return 'CameraCaptureFailed($error)';
  }
}
