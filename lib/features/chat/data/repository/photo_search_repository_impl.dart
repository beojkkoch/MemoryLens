import 'package:memorylens/features/chat/data/source/supabase_photo_search_data_source.dart';
import 'package:memorylens/features/chat/data/source/supabase_semantic_search_data_source.dart';
import 'package:memorylens/features/chat/domain/repository/photo_search_repository.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/memories/data/source/supabase_photo_data_source.dart';
import 'package:memorylens/features/memories/domain/entities/memory_photo.dart';
import 'package:memorylens/injection_container.dart';

/// The semantic search (HU-21). When the AI is busy, down or too slow, the
/// chat still answers with the search by words, which needs no AI.
class PhotoSearchRepositoryImpl implements PhotoSearchRepository {
  final SupabaseSemanticSearchDataSource _semantic = sl();
  final SupabasePhotoSearchDataSource _words = sl();
  final SupabasePhotoDataSource _photos = sl();

  @override
  Future<List<MemoryPhoto>> search(String question) async {
    final terms = SupabasePhotoSearchDataSource.termsFrom(question);
    List<String> ids;
    try {
      ids = await _semantic.photoIds(question, terms);
    } catch (e) {
      if (!fallsBackToWords(e) || terms.isEmpty) rethrow;
      ids = await _words.photoIds(terms);
    }
    return _photos.byIds(ids);
  }

  /// Without a connection the search by words fails the same way, so only
  /// the problems of the AI side are worth the second try.
  static bool fallsBackToWords(Object error) {
    return error is AppException && error.kind != AppErrorKind.network;
  }
}
