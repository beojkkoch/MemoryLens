import 'package:memorylens/features/tag_review/data/source/supabase_tag_review_data_source.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/injection_container.dart';

class TagReviewRepositoryImpl implements TagReviewRepository {
  final SupabaseTagReviewDataSource _dataSource = sl();

  @override
  Future<int> countPending() {
    return _dataSource.countPending();
  }

  @override
  Future<List<ReviewPhoto>> pending({required int offset, required int limit}) {
    return _dataSource.pending(offset: offset, limit: limit);
  }

  @override
  Future<String> renameTag(String photoId, String from, String to) {
    return _dataSource.renameTag(photoId, from, to);
  }

  @override
  Future<String> addTag(String photoId, String tag) {
    return _dataSource.addTag(photoId, tag);
  }

  @override
  Future<int> confirmReview({DateTime? upTo}) {
    return _dataSource.confirmReview(upTo: upTo);
  }

  @override
  Future<void> removeTag(String photoId, String tag) {
    return _dataSource.removeTag(photoId, tag);
  }
}
