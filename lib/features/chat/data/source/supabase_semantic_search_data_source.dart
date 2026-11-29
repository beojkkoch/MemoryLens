import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The only file that talks to the buscar-fotos Edge Function, the semantic
/// search (HU-21). The AI key lives in the function, never in the app.
class SupabaseSemanticSearchDataSource {
  static const functionName = 'buscar-fotos';

  /// The answer has to arrive in under 5 seconds (HU-21, CA6). Past this the
  /// chat answers with the word search instead of making the person wait.
  static const timeout = Duration(seconds: 5);

  final SupabaseClient _client = Supabase.instance.client;

  /// Ids of the photos of the person that answer [question], the most
  /// relevant first. [terms] are its words, which also count where they
  /// appear in the tags and data of each photo.
  Future<List<String>> photoIds(String question, List<String> terms) async {
    try {
      final response = await _client.functions
          .invoke(functionName, body: {'pregunta': question, 'palabras': terms})
          .timeout(timeout);
      return idsFrom(response.data);
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  /// Reads `{"foto_ids": ["uuid", ...]}`.
  static List<String> idsFrom(Object? data) {
    final ids = data is Map ? data['foto_ids'] : null;
    if (ids is! List) return const [];
    return [for (final id in ids) ?(id is String ? id : null)];
  }
}
