import 'dart:convert';

import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/photo_capture/domain/entities/captured_photo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the queue of photos to upload on the device, with
/// shared_preferences, so it outlives the app being closed (HU-33 CA3).
///
/// Each photo remembers who took it: another person signing in on the same
/// phone never uploads it to their account.
class CaptureQueueDataSource {
  static const key = 'memorylens.capturas_pendientes';

  static const _noSessionMessage =
      'Inicia sesión para que la foto llegue a Memory Lens.';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  final SupabaseClient _client = Supabase.instance.client;

  /// Read, change and write go one after the other, so two photos taken
  /// quickly never overwrite each other in the queue.
  Future<void> _last = Future.value();

  Future<List<CapturedPhoto>> pending() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return const [];
      final rows = await _read();
      return [
        for (final row in rows)
          if (row['usuario'] == userId) fromRow(row),
      ];
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  /// A photo with no one signed in is not queued: nobody would ever upload
  /// it, and its file would stay forever.
  Future<void> add(CapturedPhoto photo) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      return Future.error(const AppException(_noSessionMessage));
    }
    return _change((rows) {
      rows.removeWhere((row) => row['asset_id'] == photo.assetId);
      rows.add(toRow(photo, userId: userId));
    });
  }

  Future<void> remove(String assetId) {
    return _change((rows) {
      rows.removeWhere((row) => row['asset_id'] == assetId);
    });
  }

  Future<void> _change(void Function(List<Map<String, dynamic>>) change) {
    final next = _last.then((_) async {
      try {
        final rows = await _read();
        change(rows);
        await _prefs.setString(key, jsonEncode(rows));
      } catch (e, stack) {
        Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
      }
    });
    // A failed change does not block the next one.
    _last = next.catchError((_) {});
    return next;
  }

  Future<List<Map<String, dynamic>>> _read() async {
    final saved = await _prefs.getString(key);
    if (saved == null) return [];
    return (jsonDecode(saved) as List).cast<Map<String, dynamic>>();
  }

  static Map<String, dynamic> toRow(CapturedPhoto photo, {String? userId}) {
    return {
      'usuario': userId,
      'asset_id': photo.assetId,
      'ruta': photo.filePath,
      'tomada_en': photo.takenAt.toUtc().toIso8601String(),
    };
  }

  static CapturedPhoto fromRow(Map<String, dynamic> row) {
    return CapturedPhoto(
      assetId: row['asset_id'] as String,
      filePath: row['ruta'] as String,
      takenAt: DateTime.parse(row['tomada_en'] as String).toLocal(),
    );
  }
}
