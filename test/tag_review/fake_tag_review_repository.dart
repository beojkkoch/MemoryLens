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

  /// Thrown by [renameTag] when set.
  Object? renameError;

  /// When set, [renameTag] waits for it.
  Completer<void>? renameGate;

  /// Every tag saved, as (photo id, from, to).
  final List<(String, String, String)> renamed = [];

  /// Thrown by [addTag] when set.
  Object? addError;

  /// Thrown by [removeTag] when set.
  Object? removeError;

  /// When set, [removeTag] waits for it.
  Completer<void>? removeGate;

  /// Every save of a new or removed tag, in the order they arrived, as
  /// «+tag» or «-tag».
  final List<String> saves = [];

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

  /// Keeps the change, so loading the review again shows it.
  @override
  Future<String> renameTag(String photoId, String from, String to) async {
    await renameGate?.future;
    if (renameError != null) throw renameError!;
    renamed.add((photoId, from, to));
    final index = photos.indexWhere((photo) => photo.id == photoId);
    if (index >= 0) photos[index] = photos[index].withTagRenamed(from, to);
    return to;
  }

  @override
  Future<String> addTag(String photoId, String tag) async {
    if (addError != null) throw addError!;
    saves.add('+$tag');
    final index = photos.indexWhere((photo) => photo.id == photoId);
    if (index >= 0) photos[index] = photos[index].withTagAdded(tag);
    return tag;
  }

  @override
  Future<void> removeTag(String photoId, String tag) async {
    await removeGate?.future;
    if (removeError != null) throw removeError!;
    saves.add('-$tag');
    final index = photos.indexWhere((photo) => photo.id == photoId);
    if (index >= 0) photos[index] = photos[index].withTagRemoved(tag);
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
