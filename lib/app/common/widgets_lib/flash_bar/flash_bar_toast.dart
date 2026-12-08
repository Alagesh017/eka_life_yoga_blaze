import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import 'app_error_message.dart';
import 'flash_app_error.dart';

class FlashBarToast {
  static void showTopFlash(
    BuildContext context, {
    String message = '',
    String code = '',
    ErrorType errorType = ErrorType.customText,
  }) {
    showFlash(
      context: context,
      duration: const Duration(seconds: 3),
      persistent: true,
      builder: (_, controller) {
        return Flash(
          controller: controller,
          position: FlashPosition.top,
          child: FlashAppError(message, errorType, code, controller),
        );
      },
    );
  }

  static void showNotification(
    BuildContext context, {
    String message = '',
    String code = '',
    ErrorType errorType = ErrorType.customText,
  }) {
    showFlash(
      context: context,
      duration: const Duration(milliseconds: 1000),
      persistent: true,
      builder: (_, controller) {
        return Flash(
          controller: controller,
          position: FlashPosition.top,
          child: Container(
            color: AppColors.orange,
            height: 80,
            child: ListTile(
              leading: const Icon(Icons.umbrella),
              title: Text(message),
              trailing: const Icon(Icons.close),
            ),
          ),
        );
      },
    );
  }
}
