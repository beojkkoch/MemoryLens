import 'package:flutter/material.dart';

import 'package:memorylens/theme/app_theme.dart';

/// Takes the photo when the shutter is pressed (HU-32) and draws the sweep
/// over the image while it does.
///
/// The shutter is off from the tap until both the sweep and the capture have
/// finished (CA3), so a second tap never starts a second capture: the camera
/// plugin fails if one starts before the previous one returns.
class CaptureLayer extends StatefulWidget {
  /// About half a second, as CA2 asks.
  static const sweepDuration = Duration(milliseconds: 500);

  /// Takes the photo and returns the path of its file.
  final Future<String> Function() takePicture;
  final Function(String path) onCaptured;
  final Function(Object error, StackTrace stackTrace) onFailed;

  /// The controls on top. `onShutter` is null while a capture is going on;
  /// whatever else must wait for it (like switching the camera) uses it too.
  final Widget Function(Function()? onShutter) overlayBuilder;

  const CaptureLayer({
    super.key,
    required this.takePicture,
    required this.onCaptured,
    required this.onFailed,
    required this.overlayBuilder,
  });

  @override
  State<CaptureLayer> createState() {
    return _CaptureLayerState();
  }
}

class _CaptureLayerState extends State<CaptureLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: CaptureLayer.sweepDuration,
  );

  bool _capturing = false;

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    final sweep = _sweep.forward(from: 0).orCancel;
    try {
      final path = await widget.takePicture();
      if (mounted) widget.onCaptured(path);
    } catch (e, stack) {
      if (mounted) widget.onFailed(e, stack);
    }
    try {
      await sweep;
    } on TickerCanceled {
      // The screen closed in the middle of the sweep.
    }
    if (mounted) setState(() => _capturing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(child: _Sweep(animation: _sweep)),
        widget.overlayBuilder(_capturing ? null : _capture),
      ],
    );
  }
}

/// A light band that runs down the image, with a short flash at the start.
class _Sweep extends StatelessWidget {
  static const sweepKey = Key('capture-sweep');
  static const _bandHeight = 160.0;

  final AnimationController animation;

  const _Sweep({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        if (!animation.isAnimating) return const SizedBox.shrink();
        final t = Curves.easeInOut.transform(animation.value);
        return LayoutBuilder(
          builder: (context, constraints) {
            final travel = constraints.maxHeight + _bandHeight;
            return Stack(
              key: sweepKey,
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: AppColors.primaryForeground.withValues(
                    alpha: 0.35 * (1 - animation.value),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: -_bandHeight + t * travel,
                  height: _bandHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primaryForeground.withValues(alpha: 0),
                          AppColors.primaryForeground.withValues(alpha: 0.55),
                          AppColors.primaryForeground.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Key of the sweep while it runs, for the tests.
const captureSweepKey = _Sweep.sweepKey;
