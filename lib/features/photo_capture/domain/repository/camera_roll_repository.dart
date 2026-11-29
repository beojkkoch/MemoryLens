/// Adds the photos taken with the camera of the app to the gallery of the
/// device. It only adds new photos: it never changes or deletes one.
abstract class CameraRollRepository {
  /// Saves the photo at [filePath] with [takenAt] as its date, and returns
  /// its id in the gallery. Throws when the device does not let it.
  Future<String> save({required String filePath, required DateTime takenAt});
}
