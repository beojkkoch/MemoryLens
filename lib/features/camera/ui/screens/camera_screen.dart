import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:memorylens/features/camera/ui/bloc/camera_bloc.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_event.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_state.dart';
import 'package:memorylens/features/camera/ui/widgets/camera_permission_notice.dart';
import 'package:memorylens/features/camera/ui/widgets/camera_preview_view.dart';
import 'package:memorylens/theme/app_theme.dart';

/// Full-screen camera. Shows the live preview when the permission is granted
/// and explains what is going on when it is not (HU-34). Needs a CameraBloc
/// above it.
class CameraScreen extends StatefulWidget {
  /// Builds the live preview. Tests swap it because there is no camera there.
  final Widget Function(Function() onGoHome) previewBuilder;

  const CameraScreen({super.key, this.previewBuilder = _defaultPreview});

  static Widget _defaultPreview(Function() onGoHome) {
    return CameraPreviewView(onGoHome: onGoHome);
  }

  /// Leaves the camera for Recuerdos, also when it was opened as the only
  /// route.
  static void goHome(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/recuerdos');
    }
  }

  @override
  State<CameraScreen> createState() {
    return _CameraScreenState();
  }
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The person may come back from the system settings with the camera on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<CameraBloc>().add(CameraResumed());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CameraBloc, CameraState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: _body(context, state),
        );
      },
    );
  }

  Widget _body(BuildContext context, CameraState state) {
    void goHome() => CameraScreen.goHome(context);
    switch (state.access) {
      case CameraAccess.requesting:
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primaryForeground),
        );
      case CameraAccess.granted:
        return Stack(
          children: [
            Positioned.fill(child: widget.previewBuilder(goHome)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  icon: const Icon(Icons.close),
                  color: AppColors.primaryForeground,
                  tooltip: 'Cerrar cámara',
                  onPressed: goHome,
                ),
              ),
            ),
          ],
        );
      case CameraAccess.denied:
      case CameraAccess.blocked:
        return CameraPermissionNotice(
          blocked: state.access == CameraAccess.blocked,
          errorMessage: state.errorMessage,
          onRetry: () => context.read<CameraBloc>().add(CameraAccessRetried()),
          onOpenSettings: () =>
              context.read<CameraBloc>().add(CameraSettingsRequested()),
          onGoHome: goHome,
        );
    }
  }
}
