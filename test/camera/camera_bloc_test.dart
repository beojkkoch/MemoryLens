import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_bloc.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_event.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_state.dart';
import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';

import '../photo_capture/fake_photo_capture_repositories.dart';
import 'camera_test_setup.dart';
import 'fake_camera_permission_repository.dart';

void main() {
  late FakeCameraPermissionRepository permission;
  late CameraBloc bloc;

  setUp(() async {
    permission = await registerCameraFakes();
    bloc = CameraBloc();
  });

  tearDown(() => bloc.close());

  Future<void> send(List<CameraEvent> events) async {
    for (final event in events) {
      bloc.add(event);
      await pumpEventQueue();
    }
  }

  test('opening the camera asks for the permission', () async {
    await send([CameraStarted()]);

    expect(permission.requestCalls, 1);
    expect(bloc.state.access, CameraAccess.granted);
  });

  test('a denial and a blocked answer are told apart', () async {
    permission.requestResult = CameraPermissionStatus.denied;
    await send([CameraStarted()]);
    expect(bloc.state.access, CameraAccess.denied);

    permission.requestResult = CameraPermissionStatus.blocked;
    await send([CameraAccessRetried()]);
    expect(bloc.state.access, CameraAccess.blocked);
    expect(permission.requestCalls, 2);
  });

  test('«Abrir ajustes» opens the settings', () async {
    permission.requestResult = CameraPermissionStatus.blocked;
    await send([CameraStarted(), CameraSettingsRequested()]);

    expect(permission.openSettingsCalls, 1);
    expect(bloc.state.access, CameraAccess.blocked);
  });

  test('coming back with the permission on shows the preview', () async {
    permission.requestResult = CameraPermissionStatus.blocked;
    await send([CameraStarted()]);

    permission.checkResult = CameraPermissionStatus.granted;
    await send([CameraResumed()]);

    expect(bloc.state.access, CameraAccess.granted);
  });

  test('coming back still without it keeps «blocked»', () async {
    // On Android a plain check says "denied" even when it is blocked.
    permission.requestResult = CameraPermissionStatus.blocked;
    permission.checkResult = CameraPermissionStatus.denied;
    await send([CameraStarted(), CameraResumed()]);

    expect(bloc.state.access, CameraAccess.blocked);
  });

  test('a resume while the system dialog is open does nothing', () async {
    await send([CameraResumed()]);

    expect(permission.checkCalls, 0);
    expect(bloc.state.access, CameraAccess.requesting);
  });

  test('a failure while asking shows the notice with a message', () async {
    permission.error = const AppException(
      'La cámara solo está disponible en la app móvil.',
    );
    await send([CameraStarted()]);

    expect(bloc.state.access, CameraAccess.denied);
    expect(
      bloc.state.errorMessage,
      'La cámara solo está disponible en la app móvil.',
    );
  });

  test('the back camera is the default and the switch swaps it', () async {
    await send([CameraStarted()]);
    expect(bloc.state.lens, CameraLens.back);

    await send([CameraLensSwitched()]);
    expect(bloc.state.lens, CameraLens.front);

    await send([CameraLensSwitched()]);
    expect(bloc.state.lens, CameraLens.back);
  });

  test('the switch does nothing without the permission', () async {
    permission.requestResult = CameraPermissionStatus.denied;
    await send([CameraStarted(), CameraLensSwitched()]);

    expect(bloc.state.lens, CameraLens.back);
  });

  test('a photo taken keeps its path for HU-33', () async {
    await send([CameraStarted(), CameraPhotoCaptured('/tmp/a.jpg')]);

    expect(bloc.state.lastPhotoPath, '/tmp/a.jpg');
    expect(bloc.state.errorMessage, isNull);
  });

  test('a failed capture gives a message and counts each failure', () async {
    await send([
      CameraStarted(),
      CameraCaptureFailed(Exception('busy'), StackTrace.current),
    ]);
    expect(bloc.state.errorMessage, CameraBloc.captureFailedMessage);
    expect(bloc.state.noticeCount, 1);

    await send([CameraCaptureFailed(Exception('busy'), StackTrace.current)]);
    expect(bloc.state.noticeCount, 2);
    expect(bloc.state.access, CameraAccess.granted);
  });

  group('saving the photo (HU-33)', () {
    late FakeCaptureQueueRepository queue;

    setUp(() => queue = cameraImportFakes.captureQueue);

    test('a photo taken goes to the gallery and the queue', () async {
      final takenAt = DateTime(2026, 11, 29, 14, 30);
      await send([
        CameraStarted(),
        CameraPhotoCaptured('/tmp/CAP1.jpg', takenAt: takenAt),
      ]);

      expect(cameraImportFakes.cameraRoll.savedPaths, ['kept/CAP1.jpg']);
      expect(bloc.state.savedPhotos, 1);
      expect(bloc.state.noticeCount, 0);
      // The background run took it from the queue and uploaded it.
      expect(cameraImportFakes.photos.registered.single.takenAt, takenAt);
      expect(queue.photos, isEmpty);
    });

    test('without the gallery it says so, but it still goes up', () async {
      cameraImportFakes.cameraRoll.error = const AppException('Sin acceso');

      await send([CameraStarted(), CameraPhotoCaptured('/tmp/CAP1.jpg')]);

      expect(bloc.state.savedPhotos, 1);
      expect(bloc.state.errorMessage, CameraBloc.notInGalleryMessage);
      expect(bloc.state.noticeCount, 1);
      expect(cameraImportFakes.photos.registered, hasLength(1));
    });

    test('a photo that cannot be saved gives a message', () async {
      queue.addError = const AppException('Sin espacio');

      await send([CameraStarted(), CameraPhotoCaptured('/tmp/CAP1.jpg')]);

      expect(bloc.state.savedPhotos, 0);
      expect(bloc.state.errorMessage, CameraBloc.saveFailedMessage);
      expect(bloc.state.noticeCount, 1);
    });
  });
}
