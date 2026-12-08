import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

enum EkaToastType { success, error, warning, info }

class EkaToast {
  EkaToast._();

  static void show(
    BuildContext context, {
    required String message,
    EkaToastType type = EkaToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final (Color bg, IconData icon) = switch (type) {
      EkaToastType.success => (AppColors.successColor, Icons.check_circle_outline),
      EkaToastType.error => (AppColors.errorColor, Icons.error_outline),
      EkaToastType.warning => (AppColors.warningColor, Icons.warning_amber_rounded),
      EkaToastType.info => (AppColors.deepIndigo, Icons.info_outline),
    };

    showFlash<void>(
      context: context,
      duration: duration,
      barrierColor: Colors.transparent,
      barrierDismissible: true,
      builder: (context, controller) {
        return Flash(
          controller: controller,
          position: FlashPosition.top,
          child: FlashBar(
            controller: controller,
            position: FlashPosition.top,
            behavior: FlashBehavior.floating,
            backgroundColor: bg,
            elevation: 6,
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                Icon(icon, color: AppColors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: GoogleFonts.poppins(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: controller.dismiss,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: const Icon(Icons.close, color: AppColors.white, size: 20),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static void success(BuildContext context, String message) =>
      show(context, message: message, type: EkaToastType.success);

  static void error(BuildContext context, String message) =>
      show(context, message: message, type: EkaToastType.error);

  static void warning(BuildContext context, String message) =>
      show(context, message: message, type: EkaToastType.warning);

  static void info(BuildContext context, String message) =>
      show(context, message: message, type: EkaToastType.info);
}