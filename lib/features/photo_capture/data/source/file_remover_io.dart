import 'dart:io';

/// Deletes the file at [path] when it is there.
Future<void> removeFile(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}
