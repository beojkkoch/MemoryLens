import 'dart:async';

import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';

/// Serves the photos waiting for review the backend would have, the newest
/// analyzed first.
class FakeTagReviewRepository implements TagReviewRepository {
  final List<ReviewPhoto> photos = [];

  /// Thrown by every call when set.
  Object? error;

  /// Thrown by [pending] when set, for a page after the first.
  Object? pageError;

  /// When set, [pending] waits for it.
  Completer<void>? pageGate;

  /// Every page asked, as (offset, limit).
  final List<(int, int)> pages = [];

  @override
  Future<int> countPending() async {
    if (error != null) throw error!;
    return photos.length;
  }

  @override
  Future<List<ReviewPhoto>> pending({
    required int offset,
    required int limit,
  }) async {
    pages.add((offset, limit));
    await pageGate?.future;
    if (error != null) throw error!;
    if (offset > 0 && pageError != null) throw pageError!;
    return photos.skip(offset).take(limit).toList();
  }
}

/// [count] photos titled «Foto 0», «Foto 1»… with one tag each.
List<ReviewPhoto> reviewPhotos(int count) {
  return [
    for (var i = 0; i < count; i++)
      ReviewPhoto(
        id: 'p$i',
        title: 'Foto $i',
        thumbnailUrl: 'https://example.com/thumbs/p$i.jpg?token=1',
        category: 'Lugar',
        tags: ['etiqueta $i'],
      ),
  ];
}
