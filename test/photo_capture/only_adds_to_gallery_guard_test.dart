import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The camera adds its photos to the gallery of the device (HU-33 CA1), but
/// nothing of the person may be changed or deleted: only adding a new photo
/// is allowed, and only from its data source.
void main() {
  const featureDir = 'lib/features/photo_capture';
  const dataSource = 'camera_roll_data_source.dart';

  const forbidden = [
    'deleteWithIds',
    'deleteWithAssets',
    'moveToTrash',
    'moveAssetToPath',
    'copyAssetToPath',
    'removeInAlbum',
    'removeAsset',
    'createAlbum',
    'createFolder',
  ];

  List<File> featureFiles() {
    return Directory(featureDir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();
  }

  test('nothing in the camera can change or delete a photo', () {
    for (final file in featureFiles()) {
      final code = file.readAsStringSync();
      for (final call in forbidden) {
        expect(
          code,
          isNot(contains(call)),
          reason: '${file.path} uses $call, which changes the gallery',
        );
      }
    }
  });

  test('only the camera roll data source touches photo_manager', () {
    final users = featureFiles()
        .where(
          (file) => file.readAsStringSync().contains('package:photo_manager'),
        )
        .map((file) => file.uri.pathSegments.last)
        .toList();

    expect(users, [dataSource]);
  });
}
