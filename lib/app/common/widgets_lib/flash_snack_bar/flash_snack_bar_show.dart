import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../../styles/themes/text_styles.dart';
import '../flash_bar/app_error_message.dart';

// Updated MessageType enum to include warning and info
enum MessageType { success, error, warning, info }

class FlashSnackbar {
  /// [context] is optional — snackbar uses GetX overlay, not the widget tree.
  static void show(
    BuildContext? context, {
    String message = '',
    MessageType messageType = MessageType.success,
    int duration = 3,
  }) {
    Color? backgroundColor;
    Color? iconColor;
    IconData iconData;

    switch (messageType) {
      case MessageType.success:
        backgroundColor = AppColors.green50;
        iconColor = AppColors.green;
        iconData = Icons.check_circle_rounded;
        break;
      case MessageType.error:
        backgroundColor = AppColors.red50;
        iconColor = AppColors.red;
        iconData =
            Icons.error_rounded; // Changed to error_rounded for consistency
        break;
      case MessageType.warning:
        backgroundColor = AppColors.orange50;
        iconColor = AppColors.orange;
        iconData = Icons.warning_amber_rounded;
        break;
      case MessageType.info:
        backgroundColor = AppColors.blue50;
        iconColor = AppColors.blue;
        iconData = Icons.info_rounded;
        break;
    }

    Get.snackbar(
      '', // No title
      '', // No message text from GetX, using custom messageText
      snackPosition: SnackPosition.TOP,
      snackStyle: SnackStyle.FLOATING,
      duration: Duration(seconds: duration),
      onTap: (snack) {
        Get.back(); // Dismiss the snackbar on tap
      },
      isDismissible: true,
      animationDuration: const Duration(milliseconds: 450),
      backgroundColor: backgroundColor,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(left: 10, right: 10),
      titleText: const SizedBox.shrink(), // Hide default title
      messageText: Container(
        padding:
            const EdgeInsets.only(top: 10, bottom: 16, left: 16, right: 16),
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  iconData, // Dynamic icon based on messageType
                  size: 25,
                  color: iconColor, // Dynamic icon color
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, right: 8),
                    child: Text(
                      message,
                      style: f14Regular.copyWith(
                          color: AppColors.black, fontWeight: FontWeight.normal),
                    ),
                  ),
                ),
                // Close button icon
                GestureDetector(
                  // Added GestureDetector for close icon to be tappable
                  onTap: () {
                    Get.back(); // Dismiss on tapping the close icon
                  },
                  child: const Icon(Icons.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // The showNotification method remains unchanged as per the request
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
            color: AppColors.transparent,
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
