import 'dart:async';

import 'package:memorylens/features/connectivity/domain/usecases/watch_connectivity_usecase.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_change_queue_repository.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

/// A change the account will not take.
class RejectedTagChange {
  final TagChange change;
  final Object error;

  const RejectedTagChange(this.change, this.error);
}

/// What a pass over the queue did.
class TagSaveResult {
  /// The changes the account has now, with the name it saved.
  final List<(TagChange, String)> saved;

  /// The changes dropped because the account will not take them, and the
  /// later changes of the same photo, which were made on top of them.
  final List<RejectedTagChange> rejected;

  /// The changes still waiting, with no connection.
  final List<TagChange> left;

  /// The queue of the device could not be read or written, so what waits is
  /// not known.
  final bool queueFailed;

  const TagSaveResult({
    this.saved = const [],
    this.rejected = const [],
    this.left = const [],
    this.queueFailed = false,
  });

  bool get allSaved => left.isEmpty && !queueFailed;
}

/// Saves the changes of tags in the account, in the order the person made
/// them (HU-19, CA5), and keeps the ones it cannot save on the device until
/// it can (CA4, CA7).
///
/// There is a single one in the app. It runs when a change is made, when the
/// review opens, before the review is confirmed, and when the connection
/// comes back, also with the review closed. One pass at a time: a call
/// during a pass makes it go once more at the end.
class SaveTagChangesUseCase {
  /// Failures of the account other than the connection before a change is
  /// dropped, so one change never holds back the queue for ever.
  static const maxAttempts = 3;

  static const failedMessage = 'No pudimos guardar la etiqueta';

  // Looked up when used, so building it needs nothing.
  TagChangeQueueRepository get _queue => sl();
  TagReviewRepository get _photos => sl();

  final _results = StreamController<TagSaveResult>.broadcast();
  Future<TagSaveResult>? _running;
  bool _again = false;
  StreamSubscription<bool>? _connection;

  /// Every pass, for the review on screen: what was saved, what was dropped
  /// and what still waits.
  Stream<TagSaveResult> get results => _results.stream;

  /// Follows the connection: every time it comes back, the queue goes on.
  /// The first value runs it too, for what was left from the last time.
  void start() {
    if (_connection != null) return;
    var online = false;
    _connection = sl<WatchConnectivityUseCase>()().listen((now) {
      if (now && !online) unawaited(call());
      online = now;
    }, onError: (Object _) {});
  }

  /// Keeps [change] on the device, before anything is sent.
  Future<void> queue(TagChange change) {
    return _queue.add(change);
  }

  /// The changes of the signed in person still waiting.
  Future<List<TagChange>> pending() {
    return _queue.pending();
  }

  /// Sends what is waiting. Never throws: a failure of the queue itself
  /// leaves everything for the next pass.
  Future<TagSaveResult> call() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<TagSaveResult> _loop() async {
    final saved = <(TagChange, String)>[];
    final rejected = <RejectedTagChange>[];
    List<TagChange>? left;
    do {
      _again = false;
      left = await _runOnce(saved, rejected);
    } while (_again);
    final result = TagSaveResult(
      saved: saved,
      rejected: rejected,
      left: left ?? const [],
      queueFailed: left == null,
    );
    _results.add(result);
    return result;
  }

  /// What still waits after the pass, or null when the queue failed.
  Future<List<TagChange>?> _runOnce(
    List<(TagChange, String)> saved,
    List<RejectedTagChange> rejected,
  ) async {
    try {
      final dropped = <String, RejectedTagChange>{};
      for (final change in await _queue.pending()) {
        final cause = dropped[change.photoId];
        if (cause != null) {
          await _queue.remove([change.id]);
          rejected.add(RejectedTagChange(change, cause.error));
          continue;
        }
        try {
          final name = await _send(change);
          await _queue.remove([change.id]);
          saved.add((change, name));
        } catch (e) {
          // No connection: every other change would fail the same way.
          if (_isConnectionProblem(e)) break;
          final tried = change.withAttempt();
          if (_isRule(e) || tried.attempts >= maxAttempts) {
            await _queue.remove([change.id]);
            final rejection = RejectedTagChange(change, e);
            rejected.add(rejection);
            dropped[change.photoId] = rejection;
            continue;
          }
          // The account failed: it is tried again on the next pass, after
          // this one, so the order is kept.
          await _queue.update(tried);
          break;
        }
      }
      return await _queue.pending();
    } catch (_) {
      // The queue itself could not be read or written: all stays for later.
      return null;
    }
  }

  Future<String> _send(TagChange change) async {
    switch (change.kind) {
      case TagChangeKind.rename:
        return _photos.renameTag(change.photoId, change.tag, change.newTag!);
      case TagChangeKind.add:
        return _photos.addTag(change.photoId, change.tag);
      case TagChangeKind.remove:
        await _photos.removeTag(change.photoId, change.tag);
        return change.tag;
    }
  }

  bool _isConnectionProblem(Object error) {
    return error is AppException &&
        (error.kind == AppErrorKind.network ||
            error.kind == AppErrorKind.timeout);
  }

  /// A rule the account checks, like a repeated tag or one that is no longer
  /// on the photo: trying again changes nothing.
  bool _isRule(Object error) {
    return error is AppException && !error.technical;
  }
}
