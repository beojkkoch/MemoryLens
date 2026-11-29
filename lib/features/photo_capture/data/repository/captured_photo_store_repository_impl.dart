import 'dart:typed_data';

import 'package:memorylens/features/photo_capture/data/source/captured_photo_file_data_source.dart';
import 'package:memorylens/features/photo_capture/domain/repository/captured_photo_store_repository.dart';
import 'package:memorylens/injection_container.dart';

class CapturedPhotoStoreRepositoryImpl implements CapturedPhotoStoreRepository {
  final CapturedPhotoFileDataSource _dataSource = sl();

  @override
  Future<String> keep(String temporaryPath) {
    return _dataSource.keep(temporaryPath);
  }

  @override
  Future<Uint8List?> readImage(String path) {
    return _dataSource.readImage(path);
  }

  @override
  Future<Uint8List?> readThumbnail(String path) {
    return _dataSource.readThumbnail(path);
  }

  @override
  Future<void> delete(String path) {
    return _dataSource.delete(path);
  }
}
