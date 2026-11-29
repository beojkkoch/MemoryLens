import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_event.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_state.dart';
import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/camera_access/domain/usecases/check_camera_access_usecase.dart';
import 'package:memorylens/features/camera_access/domain/usecases/open_camera_settings_usecase.dart';
import 'package:memorylens/features/camera_access/domain/usecases/request_camera_access_usecase.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/injection_container.dart';

/// Decides whether the camera screen shows the preview or explains why it
/// cannot (HU-34), which camera the preview uses (HU-31) and the photos the
/// shutter takes (HU-32).
///
/// When the person comes back to the app the permission is read again, so
/// turning it on in the settings brings the preview without restarting the
/// app (CA4).
class CameraBloc extends Bloc<CameraEvent, CameraState> {
  final RequestCameraAccessUseCase _requestAccess = sl();
  final CheckCameraAccessUseCase _checkAccess = sl();
  final OpenCameraSettingsUseCase _openSettings = sl();

  CameraBloc() : super(const CameraState()) {
    on<CameraStarted>(_onRequest);
    on<CameraAccessRetried>(_onRequest);
    on<CameraSettingsRequested>(_onSettingsRequested);
    on<CameraResumed>(_onResumed);
    on<CameraLensSwitched>(_onLensSwitched);
    on<CameraPhotoCaptured>(_onPhotoCaptured);
    on<CameraCaptureFailed>(_onCaptureFailed);
  }

  static const captureFailedMessage =
      'No se pudo tomar la foto. Inténtalo de nuevo.';

  void _onPhotoCaptured(CameraPhotoCaptured event, Emitter<CameraState> emit) {
    emit(state.copyWith(lastPhotoPath: event.path));
  }

  /// The team hears about it; the person gets a message and can press the
  /// shutter again (HU-32 CA4).
  void _onCaptureFailed(CameraCaptureFailed event, Emitter<CameraState> emit) {
    addError(event.error, event.stackTrace);
    emit(
      state.copyWith(
        errorMessage: captureFailedMessage,
        captureFailures: state.captureFailures + 1,
      ),
    );
  }

  void _onLensSwitched(CameraLensSwitched event, Emitter<CameraState> emit) {
    if (state.access != CameraAccess.granted) return;
    final next = state.lens == CameraLens.back
        ? CameraLens.front
        : CameraLens.back;
    emit(state.copyWith(lens: next));
  }

  Future<void> _onRequest(CameraEvent event, Emitter<CameraState> emit) async {
    emit(state.copyWith(access: CameraAccess.requesting));
    try {
      final status = await _requestAccess();
      emit(state.copyWith(access: _accessFor(status)));
    } catch (e, stack) {
      addError(e, stack);
      emit(
        state.copyWith(
          access: CameraAccess.denied,
          errorMessage: AppException.messageFor(e),
        ),
      );
    }
  }

  Future<void> _onSettingsRequested(
    CameraSettingsRequested event,
    Emitter<CameraState> emit,
  ) async {
    try {
      await _openSettings();
    } catch (e, stack) {
      addError(e, stack);
      emit(state.copyWith(errorMessage: AppException.messageFor(e)));
    }
  }

  /// Only ever moves to granted. On Android the system dialog itself pauses
  /// and resumes the app, and a plain check there cannot tell "blocked" from
  /// "denied", so any other answer would undo what the request just said.
  Future<void> _onResumed(
    CameraResumed event,
    Emitter<CameraState> emit,
  ) async {
    if (state.access != CameraAccess.denied &&
        state.access != CameraAccess.blocked) {
      return;
    }
    try {
      final status = await _checkAccess();
      if (status == CameraPermissionStatus.granted && !emit.isDone) {
        emit(state.copyWith(access: CameraAccess.granted));
      }
    } catch (e, stack) {
      // Nothing for the person to fix: the buttons still work.
      addError(e, stack);
    }
  }

  CameraAccess _accessFor(CameraPermissionStatus status) {
    switch (status) {
      case CameraPermissionStatus.granted:
        return CameraAccess.granted;
      case CameraPermissionStatus.denied:
        return CameraAccess.denied;
      case CameraPermissionStatus.blocked:
        return CameraAccess.blocked;
    }
  }
}
