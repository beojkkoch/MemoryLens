import 'package:flutter/material.dart';

import 'package:memorylens/components/primary_button.dart';
import 'package:memorylens/theme/app_theme.dart';

/// Shown instead of the preview when the camera is not allowed (HU-34).
///
/// A plain denial offers to ask again; a blocked permission offers
/// «Abrir ajustes» because the system will not ask again. «Volver al inicio»
/// is always there so the person is never stuck on a black screen.
class CameraPermissionNotice extends StatelessWidget {
  static const message = 'Memory Lens necesita la cámara para tomar fotos';

  final bool blocked;
  final String? errorMessage;
  final Function() onRetry;
  final Function() onOpenSettings;
  final Function() onGoHome;

  const CameraPermissionNotice({
    super.key,
    required this.blocked,
    required this.onRetry,
    required this.onOpenSettings,
    required this.onGoHome,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.no_photography_outlined,
                  size: 36,
                  color: AppColors.secondaryForeground,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                blocked
                    ? 'El permiso quedó bloqueado. Actívalo desde los ajustes '
                          'del dispositivo y vuelve a la app.'
                    : 'Puedes darle permiso cuando quieras.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.error),
                ),
              ],
              const Spacer(),
              PrimaryButton(
                label: blocked ? 'Abrir ajustes' : 'Permitir cámara',
                onPressed: blocked ? onOpenSettings : onRetry,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => onGoHome(),
                  child: const Text(
                    'Volver al inicio',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
