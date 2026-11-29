import 'package:flutter/material.dart';

import 'package:memorylens/theme/app_theme.dart';

/// Everything drawn over the live preview (HU-31): a dark gradient at the
/// edges so the controls read well, the focus frame in the middle (CA4), the
/// top bar with close, AUTO and switch camera, and the bottom bar with the
/// gallery and the shutter (CA5).
class CameraControlsOverlay extends StatelessWidget {
  final Function() onClose;

  /// Null while a photo is being taken: the camera cannot change then.
  final Function()? onSwitchLens;
  final Function() onOpenGallery;

  /// Null while a photo is being taken (HU-32 CA3).
  final Function()? onShutter;

  const CameraControlsOverlay({
    super.key,
    required this.onClose,
    required this.onSwitchLens,
    required this.onOpenGallery,
    this.onShutter,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const IgnorePointer(child: _EdgeGradient()),
        const IgnorePointer(child: Center(child: FocusFrame())),
        SafeArea(
          child: Column(
            children: [
              _TopBar(onClose: onClose, onSwitchLens: onSwitchLens),
              const Spacer(),
              _BottomBar(onOpenGallery: onOpenGallery, onShutter: onShutter),
            ],
          ),
        ),
      ],
    );
  }
}

class _EdgeGradient extends StatelessWidget {
  const _EdgeGradient();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x99000000),
            Color(0x00000000),
            Color(0x00000000),
            Color(0xB3000000),
          ],
          stops: [0, 0.22, 0.7, 1],
        ),
      ),
    );
  }
}

/// White corners of a centered square, where the camera focuses.
class FocusFrame extends StatelessWidget {
  static const size = 220.0;

  const FocusFrame({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _CornersPainter()),
    );
  }
}

class _CornersPainter extends CustomPainter {
  static const _arm = 28.0;

  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryForeground
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final w = size.width;
    final h = size.height;
    final corners = [
      [Offset(0, _arm), Offset.zero, const Offset(_arm, 0)],
      [Offset(w - _arm, 0), Offset(w, 0), Offset(w, _arm)],
      [Offset(w, h - _arm), Offset(w, h), Offset(w - _arm, h)],
      [Offset(_arm, h), Offset(0, h), Offset(0, h - _arm)],
    ];
    for (final corner in corners) {
      final path = Path()
        ..moveTo(corner[0].dx, corner[0].dy)
        ..lineTo(corner[1].dx, corner[1].dy)
        ..lineTo(corner[2].dx, corner[2].dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) {
    return false;
  }
}

class _TopBar extends StatelessWidget {
  final Function() onClose;
  final Function()? onSwitchLens;

  const _TopBar({required this.onClose, required this.onSwitchLens});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close),
            color: AppColors.primaryForeground,
            tooltip: 'Cerrar cámara',
            onPressed: () => onClose(),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0x66000000),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'AUTO',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: AppColors.primaryForeground,
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.cameraswitch_outlined),
            color: AppColors.primaryForeground,
            disabledColor: AppColors.primaryForeground.withValues(alpha: 0.4),
            tooltip: 'Cambiar cámara',
            onPressed: onSwitchLens == null ? null : () => onSwitchLens!(),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final Function() onOpenGallery;
  final Function()? onShutter;

  const _BottomBar({required this.onOpenGallery, required this.onShutter});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: IconButton(
              icon: const Icon(Icons.photo_library_outlined),
              color: AppColors.primaryForeground,
              iconSize: 28,
              tooltip: 'Ir a la galería',
              onPressed: () => onOpenGallery(),
            ),
          ),
          const Spacer(),
          ShutterButton(onPressed: onShutter),
          const Spacer(),
          // Keeps the shutter centered.
          const SizedBox(width: 56),
        ],
      ),
    );
  }
}

/// Big round button that takes the photo. Dimmed while it is off.
class ShutterButton extends StatelessWidget {
  final Function()? onPressed;

  const ShutterButton({super.key, this.onPressed});

  bool get enabled => onPressed != null;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Tomar foto',
      child: GestureDetector(
        onTap: enabled ? () => onPressed!() : null,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.5,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryForeground, width: 4),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
