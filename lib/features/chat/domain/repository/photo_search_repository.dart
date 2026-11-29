import 'package:memorylens/features/memories/domain/entities/memory_photo.dart';

/// Finds the photos of the person that match a question written in their own
/// words, by what it means and not only by its exact words (HU-21).
abstract class PhotoSearchRepository {
  /// Up to 12 photos of the person, the most relevant first. Empty when
  /// nothing matches.
  Future<List<MemoryPhoto>> search(String question);
}
