import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../../../widgets/app_loader/app_loading_dots.dart';

class SwitchCameraButton extends StatelessWidget {
  final bool isSwitching;
  final bool isDisabled;
  final VoidCallback onPressed;
  const SwitchCameraButton(
      {super.key,
      required this.isSwitching,
      this.isDisabled = false,
      required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 80,
      right: 16,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(16),
        shadowColor: AppColors.black.withValues(alpha: 0.3),
        child: Container(
          height: 56.0,
          width: 56.0,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: (isSwitching || isDisabled)
                  ? [
                      AppColors.grey,
                      AppColors.grey600,
                    ]
                  : [
                      AppColors.teal700,
                      AppColors.teal900,
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: Material(
            color: AppColors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: (isSwitching || isDisabled)
                  ? null
                  : onPressed,
              child: Center(
                child: isSwitching
                    ? const AppLoadingDots.compact()
                    : Icon(
                        Platform.isIOS
                            ? Icons.flip_camera_ios_rounded
                            : Icons.flip_camera_android_rounded,
                        size: 28,
                        color: AppColors.white,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
