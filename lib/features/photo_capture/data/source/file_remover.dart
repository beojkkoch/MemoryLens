// Deleting a file needs dart:io, which the web build does not have. There the
// camera is not available, so there is nothing to delete.
export 'file_remover_stub.dart' if (dart.library.io) 'file_remover_io.dart';
