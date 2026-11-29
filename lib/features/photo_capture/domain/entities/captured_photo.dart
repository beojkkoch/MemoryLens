/// A photo taken with the camera of the app, waiting to be uploaded to
/// Memory Lens (HU-33).
class CapturedPhoto {
  /// Prefix of [assetId] when the photo could not be saved in the gallery of
  /// the device, so it got an id of its own.
  static const ownIdPrefix = 'camara-';

  /// Id of the photo in the gallery of the device, the same one the import
  /// uses (`foto.asset_id`). That way the gallery import finds it already in
  /// Memory Lens and never adds it twice (CA5).
  final String assetId;

  /// Copy of the photo kept by the app until it is uploaded.
  final String filePath;

  /// When the shutter was pressed (CA1).
  final DateTime takenAt;

  const CapturedPhoto({
    required this.assetId,
    required this.filePath,
    required this.takenAt,
  });

  /// Whether the photo is in the gallery of the device too.
  bool get inGallery => !assetId.startsWith(ownIdPrefix);

  @override
  String toString() {
    return 'CapturedPhoto($assetId, takenAt: $takenAt)';
  }
}
