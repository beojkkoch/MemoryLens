import 'package:memorylens/features/camera/ui/bloc/camera_bloc.dart';
import 'package:memorylens/features/camera_access/domain/repository/camera_permission_repository.dart';
import 'package:memorylens/features/camera_access/domain/usecases/check_camera_access_usecase.dart';
import 'package:memorylens/features/camera_access/domain/usecases/open_camera_settings_usecase.dart';
import 'package:memorylens/features/camera_access/domain/usecases/request_camera_access_usecase.dart';
import 'package:memorylens/injection_container.dart';

import '../gallery_import/gallery_import_test_setup.dart';
import 'fake_camera_permission_repository.dart';

/// The fakes behind the photos the camera saves and uploads (HU-33), from
/// the last call to [registerCameraFakes].
late GalleryImportFakes cameraImportFakes;

/// Resets the service locator and registers the camera flow on a fake
/// permission.
Future<FakeCameraPermissionRepository> registerCameraFakes() async {
  await sl.reset();
  final permission = FakeCameraPermissionRepository();
  sl.registerSingleton<CameraPermissionRepository>(permission);
  sl.registerLazySingleton(() => RequestCameraAccessUseCase());
  sl.registerLazySingleton(() => CheckCameraAccessUseCase());
  sl.registerLazySingleton(() => OpenCameraSettingsUseCase());
  sl.registerFactory(() => CameraBloc());
  cameraImportFakes = registerGalleryImportFakes();
  return permission;
}
