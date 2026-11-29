import 'dart:convert';

import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the changes of tags not saved yet on the device, with
/// shared_preferences, so they outlive the app being closed (HU-19, CA7).
///
/// Each change remembers who made it: another person signing in on the same
/// phone never sends it to their account.
class TagChangeQueueDataSource {
  static const key = 'memorylens.cambios_etiquetas';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  final SupabaseClient _client = Supabase.instance.client;

  /// Read, change and write go one after the other, so two quick changes
  /// never overwrite each other.
  Future<void> _last = Future.value();

  Future<List<TagChange>> pending() async {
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

  Future<void> add(TagChange change) {
    final userId = _client.auth.currentUser?.id;
    return _change((rows) => rows.add(toRow(change, userId: userId)));
  }

  Future<void> update(TagChange change) {
    return _change((rows) {
      final index = rows.indexWhere((row) => row['id'] == change.id);
      if (index >= 0) {
        rows[index] = toRow(change, userId: rows[index]['usuario'] as String?);
      }
    });
  }

  Future<void> remove(Iterable<String> ids) {
    final gone = ids.toSet();
    return _change(
      (rows) => rows.removeWhere((row) => gone.contains(row['id'])),
    );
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

  static Map<String, dynamic> toRow(TagChange change, {String? userId}) {
    return {
      'usuario': userId,
      'id': change.id,
      'foto': change.photoId,
      'tipo': change.kind.name,
      'etiqueta': change.tag,
      'nueva': change.newTag,
      'indice': change.index,
      'intentos': change.attempts,
    };
  }

  static TagChange fromRow(Map<String, dynamic> row) {
    return TagChange.saved(
      id: row['id'] as String,
      photoId: row['foto'] as String,
      kind: TagChangeKind.values.byName(row['tipo'] as String),
      tag: row['etiqueta'] as String,
      newTag: row['nueva'] as String?,
      index: row['indice'] as int?,
      attempts: row['intentos'] as int? ?? 0,
    );
  }
}
