import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/error_handling/domain/repository/error_log_repository.dart';
import 'package:memorylens/features/error_handling/domain/usecases/report_error_usecase.dart';
import 'package:memorylens/features/gallery_access/domain/entities/gallery_permission_status.dart';
import 'package:memorylens/features/gallery_access/domain/repository/gallery_permission_repository.dart';
import 'package:memorylens/features/gallery_access/domain/usecases/check_gallery_access_usecase.dart';
import 'package:memorylens/features/gallery_access/domain/usecases/open_gallery_settings_usecase.dart';
import 'package:memorylens/features/gallery_access/domain/usecases/request_gallery_access_usecase.dart';
import 'package:memorylens/features/gallery_import/domain/entities/device_gallery_photo.dart';
import 'package:memorylens/features/gallery_import/domain/entities/photo_origin.dart';
import 'package:memorylens/features/gallery_import/domain/usecases/count_new_photos_usecase.dart';
import 'package:memorylens/features/gallery_import/domain/usecases/import_gallery_photos_usecase.dart';
import 'package:memorylens/features/memories/domain/entities/memory_photo.dart';
import 'package:memorylens/features/memories/domain/repository/photo_repository.dart';
import 'package:memorylens/features/memories/domain/usecases/count_analyzed_photos_usecase.dart';
import 'package:memorylens/features/memories/domain/usecases/count_photos_usecase.dart';
import 'package:memorylens/features/memories/domain/usecases/get_memories_usecase.dart';
import 'package:memorylens/features/memories/ui/bloc/memories_bloc.dart';
import 'package:memorylens/features/memories/ui/bloc/memories_event.dart';
import 'package:memorylens/features/memories/ui/bloc/memories_state.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/photo_analysis_outcome.dart';
import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';
import 'package:memorylens/features/photo_capture/domain/usecases/save_captured_photo_usecase.dart';
import 'package:memorylens/features/photo_capture/domain/usecases/sync_captured_photos_usecase.dart';
import 'package:memorylens/features/photo_capture/domain/usecases/upload_captured_photos_usecase.dart';
import 'package:memorylens/injection_container.dart';

import '../error_handling/fake_error_log_repository.dart';
import '../gallery_access/fake_gallery_permission_repository.dart';
import '../gallery_import/gallery_import_test_setup.dart';
import '../memories/fake_photo_repository.dart';
import '../memories/pending_review_test_setup.dart';

void main() {
  late GalleryImportFakes fakes;
  final takenAt = DateTime(2026, 11, 29, 14, 30, 5);
  const offline = AppException('Sin conexión', kind: AppErrorKind.network);

  setUp(() async {
    await sl.reset();
    fakes = registerGalleryImportFakes();
  });

  /// Saves a photo the camera left at [temporaryPath].
  Future<CapturedPhoto> takePhoto(String temporaryPath) {
    return sl<SaveCapturedPhotoUseCase>()(
      temporaryPath: temporaryPath,
      takenAt: takenAt,
    );
  }

  group('saving the photo (CA1)', () {
    test('it goes to the gallery and to the queue with its date', () async {
      final photo = await takePhoto('/tmp/CAP1.jpg');

      expect(fakes.captureFiles.files, {'kept/CAP1.jpg'});
      expect(fakes.cameraRoll.savedPaths, ['kept/CAP1.jpg']);
      expect(fakes.cameraRoll.dates[photo.assetId], takenAt);
      expect(photo.inGallery, isTrue);
      expect(fakes.captureQueue.photos.single.assetId, photo.assetId);
      expect(fakes.captureQueue.photos.single.takenAt, takenAt);
    });

    test('a gallery that says no still queues it with its own id', () async {
      fakes.cameraRoll.error = const AppException('Sin acceso');

      final photo = await takePhoto('/tmp/CAP1.jpg');

      expect(photo.inGallery, isFalse);
      expect(photo.assetId, startsWith(CapturedPhoto.ownIdPrefix));
      expect(fakes.captureQueue.photos.single.assetId, photo.assetId);
    });

    test('if the file cannot be kept nothing is queued', () async {
      fakes.captureFiles.keepError = const AppException('Sin espacio');

      await expectLater(takePhoto('/tmp/CAP1.jpg'), throwsA(isA<Object>()));
      expect(fakes.captureQueue.photos, isEmpty);
      expect(fakes.cameraRoll.savedPaths, isEmpty);
    });
  });

  group('uploading the queue (CA1, CA3)', () {
    test(
      'uploads with its date as a camera photo and empties the queue',
      () async {
        final photo = await takePhoto('/tmp/CAP1.jpg');

        final uploaded = await sl<UploadCapturedPhotosUseCase>()();

        expect(uploaded, 1);
        expect(fakes.photos.uploadCounts, {photo.assetId: 1});
        final registered = fakes.photos.registered.single;
        expect(registered.assetId, photo.assetId);
        expect(registered.takenAt, takenAt);
        expect(fakes.photos.origins[photo.assetId], PhotoOrigin.camera);
        expect(fakes.captureQueue.photos, isEmpty);
        expect(fakes.captureFiles.deleted, ['kept/CAP1.jpg']);
      },
    );

    test('without connection the photos wait in the queue', () async {
      final first = await takePhoto('/tmp/CAP1.jpg');
      await takePhoto('/tmp/CAP2.jpg');
      fakes.photos.uploadErrors[first.assetId] = offline;

      await expectLater(
        sl<UploadCapturedPhotosUseCase>()(),
        throwsA(isA<AppException>()),
      );

      expect(fakes.captureQueue.photos, hasLength(2));
      expect(fakes.captureFiles.files, hasLength(2));
      expect(fakes.photos.registered, isEmpty);
    });

    test(
      'a photo whose file is gone leaves the queue, the rest go on',
      () async {
        final lost = await takePhoto('/tmp/CAP1.jpg');
        final kept = await takePhoto('/tmp/CAP2.jpg');
        fakes.captureFiles.files.remove(lost.filePath);

        final uploaded = await sl<UploadCapturedPhotosUseCase>()();

        expect(uploaded, 1);
        expect(fakes.photos.uploadCounts.keys, [kept.assetId]);
        expect(fakes.captureQueue.photos, isEmpty);
      },
    );
  });

  group('a photo that cannot be uploaded', () {
    late FakeErrorLogRepository log;
    const rejected = AppException('Rechazada', kind: AppErrorKind.server);

    setUp(() {
      log = FakeErrorLogRepository();
      sl.registerSingleton<ErrorLogRepository>(log);
      sl.registerLazySingleton(() => ReportErrorUseCase());
    });

    test('does not hold back the ones after it', () async {
      final stuck = await takePhoto('/tmp/CAP1.jpg');
      final next = await takePhoto('/tmp/CAP2.jpg');
      fakes.photos.uploadErrors[stuck.assetId] = rejected;

      final uploaded = await sl<UploadCapturedPhotosUseCase>()();

      expect(uploaded, 1);
      expect(fakes.photos.registered.map((p) => p.assetId), [next.assetId]);
      // It stays for the next run, and the team hears about it.
      expect(fakes.captureQueue.photos.single.assetId, stuck.assetId);
      expect(fakes.captureFiles.files, {stuck.filePath});
      expect(log.reports.single.action, 'UploadCapturedPhotos');
    });

    test('goes up in a later run once it can', () async {
      final stuck = await takePhoto('/tmp/CAP1.jpg');
      fakes.photos.uploadErrors[stuck.assetId] = rejected;
      await sl<UploadCapturedPhotosUseCase>()();

      fakes.photos.uploadErrors.clear();
      final uploaded = await sl<UploadCapturedPhotosUseCase>()();

      expect(uploaded, 1);
      expect(fakes.captureQueue.photos, isEmpty);
    });

    test('the ones uploaded around it are still analyzed', () async {
      final stuck = await takePhoto('/tmp/CAP1.jpg');
      final next = await takePhoto('/tmp/CAP2.jpg');
      fakes.photos.uploadErrors[stuck.assetId] = rejected;

      await sl<SyncCapturedPhotosUseCase>()();

      expect(fakes.analysis.calls.expand((c) => c), contains(next.assetId));
    });
  });

  group('with no one signed in', () {
    test('the photo is not queued, and its copy goes if it is in the '
        'gallery', () async {
      fakes.captureQueue.addError = const AppException('Inicia sesión');

      await expectLater(
        takePhoto('/tmp/CAP1.jpg'),
        throwsA(isA<AppException>()),
      );

      expect(fakes.captureQueue.photos, isEmpty);
      expect(fakes.cameraRoll.savedPaths, ['kept/CAP1.jpg']);
      expect(fakes.captureFiles.files, isEmpty);
    });

    test('a photo that is not in the gallery keeps its copy', () async {
      fakes.cameraRoll.error = const AppException('Sin acceso a la galería');
      fakes.captureQueue.addError = const AppException('Inicia sesión');

      await expectLater(
        takePhoto('/tmp/CAP1.jpg'),
        throwsA(isA<AppException>()),
      );

      expect(fakes.captureFiles.files, {'kept/CAP1.jpg'});
    });
  });

  group('in the background (CA2, CA3)', () {
    late SyncCapturedPhotosUseCase sync;
    late List<DateTime> saved;

    setUp(() {
      sync = sl<SyncCapturedPhotosUseCase>();
      saved = [];
      sync.saved.listen(saved.add);
    });

    test('uploads and sends the photo to the analysis', () async {
      final photo = await takePhoto('/tmp/CAP1.jpg');

      await sync();
      await pumpEventQueue();

      expect(fakes.analysis.done[photo.assetId], PhotoAnalysisOutcome.analyzed);
      expect(saved, hasLength(1));
    });

    test('with nothing to upload it does not call the analysis', () async {
      await sync();

      expect(fakes.analysis.calls, isEmpty);
      expect(saved, isEmpty);
    });

    test('offline, the photo goes up once the connection comes back', () async {
      fakes.network.online = false;
      sync.start();
      final photo = await takePhoto('/tmp/CAP1.jpg');
      fakes.photos.uploadErrors[photo.assetId] = offline;

      await sync();
      expect(fakes.captureQueue.photos, hasLength(1));
      expect(saved, isEmpty);

      fakes.photos.uploadErrors.clear();
      fakes.network.setOnline(true);
      await pumpEventQueue();

      expect(fakes.captureQueue.photos, isEmpty);
      expect(fakes.analysis.done[photo.assetId], PhotoAnalysisOutcome.analyzed);
      expect(saved, hasLength(1));
    });

    test(
      'an analysis cut by the connection is finished by the next run',
      () async {
        final photo = await takePhoto('/tmp/CAP1.jpg');
        fakes.analysis.nextErrors.add(offline);

        await sync();
        expect(fakes.captureQueue.photos, isEmpty);
        expect(fakes.analysis.done, isEmpty);

        await sync();
        await pumpEventQueue();
        expect(
          fakes.analysis.done[photo.assetId],
          PhotoAnalysisOutcome.analyzed,
        );
        expect(saved, hasLength(1));
      },
    );

    test('a photo taken during a run goes up in the same call', () async {
      await takePhoto('/tmp/CAP1.jpg');
      final running = sync();
      final second = await takePhoto('/tmp/CAP2.jpg');
      final again = sync();

      await Future.wait([running, again]);

      expect(fakes.photos.uploadCounts[second.assetId], 1);
      expect(fakes.photos.uploadCounts.values, everyElement(1));
      expect(fakes.captureQueue.photos, isEmpty);
    });
  });

  group('no duplicates with the gallery (CA5)', () {
    late FakeGalleryPermissionRepository permission;

    setUp(() {
      permission = FakeGalleryPermissionRepository()
        ..checkResult = GalleryPermissionStatus.granted;
      sl.registerSingleton<GalleryPermissionRepository>(permission);
    });

    test('after it is uploaded the gallery does not count it as new', () async {
      final photo = await takePhoto('/tmp/CAP1.jpg');
      fakes.gallery.photos.add(
        DeviceGalleryPhoto(assetId: photo.assetId, takenAt: takenAt),
      );

      await sl<UploadCapturedPhotosUseCase>()();

      expect(await sl<CountNewPhotosUseCase>()(), 0);
      await sl<ImportGalleryPhotosUseCase>()().drain<void>();
      expect(fakes.photos.uploadCounts[photo.assetId], 1);
    });

    test('found first by the gallery, both use the same id', () async {
      final photo = await takePhoto('/tmp/CAP1.jpg');
      fakes.gallery.photos.add(
        DeviceGalleryPhoto(assetId: photo.assetId, takenAt: takenAt),
      );
      await sl<ImportGalleryPhotosUseCase>()().drain<void>();

      await sl<UploadCapturedPhotosUseCase>()();

      // The paths and the row only depend on the id, so the second upload
      // replaces the files and the row stays one (upsert on asset_id).
      expect(fakes.photos.registered.map((p) => p.assetId).toSet(), {
        photo.assetId,
      });
      expect(fakes.photos.origins[photo.assetId], PhotoOrigin.camera);
    });
  });

  group('Recuerdos (CA4)', () {
    late FakePhotoRepository photos;
    late MemoriesBloc bloc;

    setUp(() async {
      photos = FakePhotoRepository();
      sl.registerSingleton<PhotoRepository>(photos);
      sl.registerSingleton<GalleryPermissionRepository>(
        FakeGalleryPermissionRepository(),
      );
      sl.registerLazySingleton(() => RequestGalleryAccessUseCase());
      sl.registerLazySingleton(() => CheckGalleryAccessUseCase());
      sl.registerLazySingleton(() => OpenGallerySettingsUseCase());
      sl.registerLazySingleton(() => CountPhotosUseCase());
      registerPendingReviewFake();
      sl.registerLazySingleton(() => GetMemoriesUseCase());
      sl.registerLazySingleton(() => CountAnalyzedPhotosUseCase());
      bloc = MemoriesBloc();
    });

    tearDown(() => bloc.close());

    test('once analyzed, the photo shows up under «Hoy»', () async {
      final now = DateTime.now();
      photos.photoCount = 1;
      photos.analyzedPhotos = [
        memoryPhoto('old', takenAt: DateTime(2024, 6, 15, 9)),
      ];
      bloc.add(MemoriesStarted());
      await pumpEventQueue();
      expect(bloc.state.timeline.photos.map((p) => p.id), ['old']);

      final photo = await takePhoto('/tmp/CAP1.jpg');
      // What the account answers once the analysis saved it.
      photos.photoCount = 2;
      photos.analyzedPhotos = [
        MemoryPhoto(id: photo.assetId, title: 'Café', takenAt: now),
        ...photos.analyzedPhotos,
      ];
      photos.recentIds.add(photo.assetId);
      await sl<SyncCapturedPhotosUseCase>()();
      await pumpEventQueue();

      final groups = bloc.state.timeline.groups;
      expect(groups.first.photos.single.id, photo.assetId);
      expect(groups.first.day, DateTime(now.year, now.month, now.day));
      expect(bloc.state.analyzedCount, 2);
      expect(bloc.state.status, MemoriesStatus.ready);
    });

    test('a person with no photos gets the whole timeline', () async {
      bloc.add(MemoriesStarted());
      await pumpEventQueue();
      expect(bloc.state.hasPhotos, isFalse);

      final photo = await takePhoto('/tmp/CAP1.jpg');
      photos.photoCount = 1;
      photos.analyzedPhotos = [
        MemoryPhoto(id: photo.assetId, title: 'Café', takenAt: DateTime.now()),
      ];
      await sl<SyncCapturedPhotosUseCase>()();
      await pumpEventQueue();

      expect(bloc.state.hasPhotos, isTrue);
      expect(bloc.state.timeline.photos.single.id, photo.assetId);
    });

    test('opening Recuerdos uploads what was left in the queue', () async {
      final photo = await takePhoto('/tmp/CAP1.jpg');

      bloc.add(MemoriesStarted());
      await pumpEventQueue();

      expect(fakes.photos.uploadCounts[photo.assetId], 1);
      expect(fakes.captureQueue.photos, isEmpty);
    });
  });
}
