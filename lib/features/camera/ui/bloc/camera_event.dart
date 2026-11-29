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
