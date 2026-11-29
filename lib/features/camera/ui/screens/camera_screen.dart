import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:memorylens/features/camera/ui/bloc/camera_bloc.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_event.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_state.dart';
import 'package:memorylens/features/camera/ui/widgets/camera_controls_overlay.dart';
import 'package:memorylens/features/camera/ui/widgets/camera_permission_notice.dart';
import 'package:memorylens/features/camera/ui/widgets/camera_preview_view.dart';
import 'package:memorylens/features/camera/ui/widgets/capture_layer.dart';
import 'package:memorylens/theme/app_theme.dart';

/// Builds the live preview of [lens], with the layer of [layerBuilder] on top
/// once it is live. The preview hands the layer the function that takes a
/// photo.
typedef CameraPreviewBuilder =
    Widget Function(
      CameraLens lens,
      Widget Function(Future<String> Function() takePicture) layerBuilder,
      Function() onGoHome,
    );

/// Full-screen camera (HU-31). Shows the live preview with its controls when
/// the permission is granted and explains what is going on when it is not
/// (HU-34). Needs a CameraBloc above it.
class CameraScreen extends StatefulWidget {
  /// Tests swap it because there is no camera there.
  final CameraPreviewBuilder previewBuilder;

  const CameraScreen({super.key, this.previewBuilder = _defaultPreview});

  static Widget _defaultPreview(
    CameraLens lens,
    Widget Function(Future<String> Function() takePicture) layerBuilder,
    Function() onGoHome,
  ) {
    return CameraPreviewView(
      lens: lens,
      layerBuilder: layerBuilder,
      onGoHome: onGoHome,
    );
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
    // The device back button does the same as «X» (CA6): when the camera is
    // the only route it opens Recuerdos instead of leaving the app.
    final canPop = Navigator.of(context).canPop();
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) CameraScreen.goHome(context);
      },
      // A failed capture (HU-32 CA4) or a photo that could not be saved
      // (HU-33) tells the person and leaves the shutter ready for another
      // try. The message floats above the bottom bar so
      // it never covers the shutter.
      child: BlocListener<CameraBloc, CameraState>(
        listenWhen: (previous, current) =>
            current.noticeCount > previous.noticeCount,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? ''),
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 140),
              ),
            );
        },
        child: BlocBuilder<CameraBloc, CameraState>(
          builder: (context, state) {
            return Scaffold(
              backgroundColor: Colors.black,
              body: _body(context, state),
            );
          },
        ),
      ),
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
        final bloc = context.read<CameraBloc>();
        return widget.previewBuilder(
          state.lens,
          (takePicture) => CaptureLayer(
            takePicture: takePicture,
            onCaptured: (path) => bloc.add(CameraPhotoCaptured(path)),
            onFailed: (error, stack) =>
                bloc.add(CameraCaptureFailed(error, stack)),
            overlayBuilder: (onShutter) => CameraControlsOverlay(
              onClose: goHome,
              // The camera cannot change while a photo is being taken.
              onSwitchLens: onShutter == null
                  ? null
                  : () => bloc.add(CameraLensSwitched()),
              // The gallery of Memory Lens is Recuerdos.
              onOpenGallery: goHome,
              onShutter: onShutter,
            ),
          ),
          goHome,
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
