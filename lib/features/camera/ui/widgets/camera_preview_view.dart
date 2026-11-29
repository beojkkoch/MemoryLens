import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'package:memorylens/features/camera/ui/bloc/camera_state.dart';
import 'package:memorylens/theme/app_theme.dart';

/// Live image of the chosen camera, filling the screen, with [overlay] (the
/// frame and the controls) on top once the image is live. Only built once the
/// permission is granted.
///
/// The camera is released when the app leaves the foreground and opened again
/// when it comes back, as the camera plugin asks for. If it cannot be opened
/// a message replaces the black preview, with a way back home.
class CameraPreviewView extends StatefulWidget {
  final CameraLens lens;
  final Widget overlay;
  final Function() onGoHome;

  const CameraPreviewView({
    super.key,
    required this.lens,
    required this.overlay,
    required this.onGoHome,
  });

  @override
  State<CameraPreviewView> createState() {
    return _CameraPreviewViewState();
  }
}

class _CameraPreviewViewState extends State<CameraPreviewView>
    with WidgetsBindingObserver {
  static const _failedMessage = 'No se pudo abrir la cámara.';

  CameraController? _controller;
  String? _error;

  /// Bumped every time the camera is released, so an opening that finishes
  /// late does not keep a camera nobody shows.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release();
    super.dispose();
  }

  /// Swapping the camera releases the one in use and opens the other.
  @override
  void didUpdateWidget(CameraPreviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lens != widget.lens) {
      _release();
      _open();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_controller != null) setState(_release);
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _open();
    }
  }

  Future<void> _open() async {
    final generation = ++_generation;
    if (_error != null) setState(() => _error = null);
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('noCamera', null);
      final wanted = widget.lens == CameraLens.front
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      // A device with a single camera keeps using it.
      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == wanted,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted || generation != _generation) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
      await controller?.dispose();
      if (!mounted || generation != _generation) return;
      setState(() => _error = _failedMessage);
    }
  }

  void _release() {
    _generation++;
    _controller?.dispose();
    _controller = null;
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return _PreviewError(
        message: _error!,
        onRetry: _open,
        onGoHome: widget.onGoHome,
      );
    }
    final controller = _controller;
    final size = controller?.value.previewSize;
    if (controller == null || size == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryForeground),
      );
    }
    // The preview size comes in landscape; in portrait the sides swap.
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: size.height,
              height: size.width,
              child: CameraPreview(controller),
            ),
          ),
        ),
        widget.overlay,
      ],
    );
  }
}

class _PreviewError extends StatelessWidget {
  final String message;
  final Function() onRetry;
  final Function() onGoHome;

  const _PreviewError({
    required this.message,
    required this.onRetry,
    required this.onGoHome,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.primaryForeground,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => onRetry(),
              child: const Text('Reintentar'),
            ),
            TextButton(
              onPressed: () => onGoHome(),
              child: const Text('Volver al inicio'),
            ),
          ],
        ),
      ),
    );
  }
}
