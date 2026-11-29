import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/analysis_busy_exception.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/analysis_progress.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/photo_analysis_outcome.dart';
import 'package:memorylens/features/photo_analysis/domain/repository/photo_analysis_repository.dart';
import 'package:memorylens/features/photo_analysis/domain/usecases/analyze_pending_photos_usecase.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_photo_analysis_repository.dart';

void main() {
  const noConnection = AppException(
    'No pudimos conectarnos.',
    kind: AppErrorKind.network,
  );

  late FakePhotoAnalysisRepository analysis;
  late List<Duration> waits;
  late AnalyzePendingPhotosUseCase analyze;

  setUp(() async {
    await sl.reset();
    analysis = FakePhotoAnalysisRepository();
    sl.registerSingleton<PhotoAnalysisRepository>(analysis);
    waits = [];
    analyze = AnalyzePendingPhotosUseCase(wait: (d) async => waits.add(d));
  });

  List<String> photos(int count) => List.generate(count, (i) => 'f$i');

  test('analyzes every pending photo, a few per call', () async {
    analysis.extraPhotos.addAll(photos(10));

    final progress = await analyze().toList();

    expect(progress.first.total, 10);
    expect(progress.first.analyzed, 0);
    expect(progress.last.analyzed, 10);
    expect(progress.last.failed, 0);
    expect(analysis.calls.map((c) => c.length), [4, 4, 2]);
    expect(analysis.done.keys.toSet(), photos(10).toSet());
  });

  group('in turn, for the work in the background (HU-11, HU-33)', () {
    test('two runs at the same time never send a photo twice', () async {
      analysis.extraPhotos.addAll(photos(6));
      analysis.gate = Completer<void>();

      final first = analyze.inTurn();
      final second = analyze.inTurn();
      await pumpEventQueue();
      // The second waits for the first, which is held by the AI.
      expect(
        analysis.calls,
        hasLength(AnalyzePendingPhotosUseCase.parallelCalls),
      );

      analysis.gate!.complete();
      await Future.wait([first, second]);

      final sent = analysis.calls.expand((c) => c).toList();
      expect(sent.toSet(), photos(6).toSet());
      expect(sent, hasLength(6));
    });

    test(
      'the second takes what was left pending when its turn comes',
      () async {
        analysis.extraPhotos.addAll(photos(2));
        analysis.gate = Completer<void>();

        final first = analyze.inTurn();
        await pumpEventQueue();
        // A photo of the camera arrives while the first run works.
        analysis.extraPhotos.add('nueva');
        final second = analyze.inTurn();

        analysis.gate!.complete();
        await Future.wait([first, second]);

        expect(analysis.done.keys.toSet(), {...photos(2), 'nueva'});
      },
    );

    test(
      'a failed run is told to who asked, and the next one goes on',
      () async {
        analysis.extraPhotos.addAll(photos(2));
        analysis.backlogError = const AppException(
          'No pudimos conectarnos.',
          kind: AppErrorKind.network,
        );

        await expectLater(analyze.inTurn(), throwsA(isA<AppException>()));

        analysis.backlogError = null;
        await analyze.inTurn();
        expect(analysis.done.keys.toSet(), photos(2).toSet());
      },
    );
  });

  test('128 photos take 32 calls (HU-08, CA6)', () async {
    analysis.extraPhotos.addAll(photos(128));

    final progress = await analyze().toList();

    expect(analysis.calls, hasLength(32));
    expect(progress.last.analyzed, 128);
  });

  test('the progress changes every time a call ends (HU-10, CA2)', () async {
    analysis.extraPhotos.addAll(photos(10));

    final progress = await analyze().toList();

    // The first emit, then one per call, each with the photos really done.
    expect(progress.map((p) => p.analyzed), [0, 4, 8, 10]);
    expect(progress.every((p) => p.total == 10), isTrue);
  });

  test('goes on from where it stopped and does not resend photos', () async {
    analysis.extraPhotos.addAll(photos(6));
    analysis.done['f0'] = PhotoAnalysisOutcome.analyzed;
    analysis.done['f1'] = PhotoAnalysisOutcome.failed;

    final progress = await analyze().toList();

    expect(progress.first.total, 6);
    expect(progress.first.analyzed, 1);
    expect(progress.first.failed, 1);
    expect(analysis.calls.expand((c) => c), ['f2', 'f3', 'f4', 'f5']);
    expect(progress.last.analyzed, 5);
  });

  test('nothing pending is not a call', () async {
    final progress = await analyze().toList();

    expect(progress, hasLength(1));
    expect(progress.single.total, 0);
    expect(analysis.calls, isEmpty);
  });

  test('a photo that failed once is tried again (HU-10, CA6)', () async {
    analysis.extraPhotos.addAll(photos(3));
    analysis.flaky['f1'] = 2;

    final last = await analyze().last;

    expect(last.analyzed, 3);
    expect(last.failed, 0);
    expect(analysis.calls.where((c) => c.contains('f1')), hasLength(3));
  });

  test('a call that keeps failing marks its photos as «No analizada» and '
      'the rest goes on', () async {
    analysis.extraPhotos.addAll(photos(8));
    const broken = AppException(
      'Tuvimos un problema.',
      kind: AppErrorKind.server,
    );
    // Every attempt of the call with f0 (f0 to f3) fails.
    analysis.callErrors['f0'] = broken;

    final last = await analyze().last;

    expect(analysis.markedFailed, ['f0', 'f1', 'f2', 'f3']);
    expect(analysis.calls.where((c) => c.contains('f0')), hasLength(3));
    expect(last.failed, 4);
    expect(last.analyzed, 4);
    expect(
      waits.where((w) => w == AnalyzePendingPhotosUseCase.retryPause),
      hasLength(2),
    );
  });

  test('a photo the AI cannot describe does not stop the others', () async {
    analysis.extraPhotos.addAll(photos(5));
    analysis.blocked.add('f2');

    final last = await analyze().last;

    // It used its 3 attempts before being «No analizada».
    expect(analysis.attempts['f2'], 3);
    expect(last.analyzed, 4);
    expect(last.failed, 1);
  });

  test('waits when the AI asks to and tries the same call again', () async {
    analysis.extraPhotos.addAll(photos(3));
    analysis.nextErrors.add(const AnalysisBusyException(Duration(seconds: 30)));

    final last = await analyze().last;

    expect(waits, [const Duration(seconds: 30)]);
    expect(analysis.calls, [
      ['f0', 'f1', 'f2'],
      ['f0', 'f1', 'f2'],
    ]);
    expect(last.analyzed, 3);
  });

  test('gives up with a clear message when the AI stays busy', () async {
    analysis.extraPhotos.addAll(photos(2));
    for (var i = 0; i <= AnalyzePendingPhotosUseCase.maxBusyRetries; i++) {
      analysis.nextErrors.add(
        const AnalysisBusyException(Duration(seconds: 5)),
      );
    }

    await expectLater(
      analyze().last,
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          AnalyzePendingPhotosUseCase.busyMessage,
        ),
      ),
    );
    expect(waits, hasLength(AnalyzePendingPhotosUseCase.maxBusyRetries));
    expect(analysis.done, isEmpty);
  });

  test(
    'while a call works, the saved counts are read again (HU-10, CA3)',
    () async {
      analysis.extraPhotos.addAll(photos(4));
      analysis.gate = Completer<void>();
      analyze = AnalyzePendingPhotosUseCase(
        wait: (d) async => waits.add(d),
        refreshEvery: const Duration(milliseconds: 10),
      );
      final emitted = <AnalysisProgress>[];
      final done = analyze().forEach(emitted.add);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        emitted.length,
        greaterThan(1),
        reason: 'news even with no change',
      );
      expect(emitted.last.analyzed, 0);

      // The function already saved f0 but has not answered yet.
      analysis.done['f0'] = PhotoAnalysisOutcome.analyzed;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emitted.last.analyzed, 1);

      analysis.gate!.complete();
      await done;
      // The answer of the call does not count f0 twice.
      expect(emitted.last.analyzed, 4);
      expect(emitted.last.total, 4);
    },
  );

  test('the refresh stops when the run ends', () async {
    analysis.extraPhotos.addAll(photos(2));
    analyze = AnalyzePendingPhotosUseCase(
      wait: (d) async => waits.add(d),
      refreshEvery: const Duration(milliseconds: 5),
    );

    await analyze().toList();
    final reads = analysis.doneCountsCalls;
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(analysis.doneCountsCalls, reads);
  });

  test(
    'a lost connection is thrown after counting the rest of the round',
    () async {
      analysis.extraPhotos.addAll(photos(8));
      // The first round is two calls: one fails, the other one goes through.
      analysis.nextErrors.add(noConnection);
      final emitted = <AnalysisProgress>[];

      await expectLater(
        analyze().forEach(emitted.add),
        throwsA(same(noConnection)),
      );
      expect(analysis.calls, hasLength(2));
      expect(emitted.last.analyzed, 4);

      // Running it again only sends the photos still pending.
      analysis.calls.clear();
      final last = await analyze().last;
      expect(analysis.calls, hasLength(1));
      expect(analysis.calls.single, hasLength(4));
      expect(last.analyzed, 8);
    },
  );
}
