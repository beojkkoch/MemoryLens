import 'dart:async';

import 'package:memorylens/features/connectivity/domain/usecases/watch_connectivity_usecase.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/error_handling/domain/usecases/report_error_usecase.dart';
import 'package:memorylens/features/photo_analysis/domain/usecases/analyze_pending_photos_usecase.dart';
import 'package:memorylens/features/photo_capture/domain/usecases/upload_captured_photos_usecase.dart';
import 'package:memorylens/injection_container.dart';

/// Uploads the photos taken with the camera and sends them to the analysis
/// (HU-33 CA2), in the background: it keeps going after the camera closes
/// (HU-31 CA7).
///
/// There is a single one in the app. It runs when a photo is taken, when
/// Recuerdos opens and when the connection comes back (CA3), one run at a
/// time: a call during a run makes it go once more at the end.
class SyncCapturedPhotosUseCase {
  /// Where a failure of the background work is said to happen in the team
  /// log, since no screen is behind it.
  static const logScreen = 'segundo plano';

  // Looked up when used, so building it needs nothing.
  UploadCapturedPhotosUseCase get _upload => sl();
  AnalyzePendingPhotosUseCase get _analyze => sl();

  final _saved = StreamController<DateTime>.broadcast();
  Future<void>? _running;
  bool _again = false;

  /// A run failed after uploading photos, or before their analysis ended (the
  /// connection dropped), so the next run analyzes even with nothing to
  /// upload.
  bool _owesAnalysis = false;

  StreamSubscription<bool>? _connection;

  /// When a run ends having uploaded or analyzed photos, it emits the moment
  /// it started, so Recuerdos asks for what was analyzed since (CA4).
  Stream<DateTime> get saved => _saved.stream;

  /// Follows the connection: every time it comes back, the queue goes on.
  /// The first value runs it too, for what was left from the last time.
  void start() {
    if (_connection != null) return;
    var online = false;
    _connection = sl<WatchConnectivityUseCase>()().listen(
      (now) {
        if (now && !online) unawaited(call());
        online = now;
      },
      // Without the connection stream, the other triggers still work.
      onError: (Object _) {},
    );
  }

  /// Never throws: what fails stays in the queue for the next run.
  Future<void> call() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      await _runOnce();
    } while (_again);
  }

  Future<void> _runOnce() async {
    final startedAt = DateTime.now();
    try {
      final uploaded = await _upload();
      if (uploaded == 0 && !_owesAnalysis) return;
      _owesAnalysis = true;
      // In turn with the new photos of the device (HU-11).
      await _analyze.inTurn();
      _owesAnalysis = false;
      _saved.add(startedAt);
    } catch (e, stack) {
      // Some photos may have gone up before the failure, so the next run
      // analyzes in any case. Asking for an analysis with nothing pending
      // costs nothing.
      _owesAnalysis = true;
      // No connection or no session: the queue waits, nothing to report.
      if (_isExpected(e)) return;
      await sl<ReportErrorUseCase>()(
        screen: logScreen,
        action: 'SyncCapturedPhotos',
        error: e,
        stackTrace: stack,
      );
    }
  }

  bool _isExpected(Object error) {
    return error is AppException &&
        (!error.technical ||
            error.kind == AppErrorKind.network ||
            error.kind == AppErrorKind.timeout);
  }
}
