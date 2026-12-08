// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../../styles/themes/text_styles.dart';
import '../../utils/view_port.dart';
import 'success_check/success_tick.dart';

class UITools {
  static Function wrappedShowDialog = showDialog;
  static Function navigatorPop = Navigator.pop;

  static void _circularSpinner(BuildContext context, {required bool show}) {
    if (show) {
      wrappedShowDialog<void>(
          context: context,
          barrierDismissible: false,
          barrierColor: AppColors.black60,
          builder: (context) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.goldyellow,
                strokeWidth: 1.75,
              ),
            );
          });
    } else {
      Get.back();
    }
  }

  static double screenHeight(BuildContext context, [int percentage = 100]) {
    return MediaQuery.of(context).size.height * (percentage / 100);
  }

  static bool isTablet() {
    final data = MediaQueryData.fromView(WidgetsBinding.instance.window);
    return data.size.shortestSide > 600;
  }

  static void clearFocus() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  static void spinner(BuildContext context, {required bool show}) {
    _circularSpinner(context, show: show);
  }

  static Future<Widget?> showSuccessBottomSheet() {
    return showModalBottomSheet(
      sheetAnimationStyle: AnimationStyle.noAnimation,
      backgroundColor: AppColors.brandPrimaryColor,
      context: Get.context!,
      builder: (bc) {
        return SizedBox(
          height: SizeConstraints.logicalHeight,
          child: Column(
            children: [
              SizedBox(height: SizeConstraints.logicalHeight * 0.12),
              SizedBox(
                  height: ((SizeConstraints.logicalHeight * 0.12) / 2) - 10),
              const SuccessTick(),
              const SizedBox(height: 10),
              Text('Payment Successful',
                  style: f18RegularWhite.copyWith(
                      color: AppColors.green, fontWeight: FontWeight.w600))
            ],
          ),
        );
      },
      isScrollControlled: true,
    );
  }

  static void closeAllDialoges({required String showRoute}) {
    Get.closeAllSnackbars();
    Navigator.popUntil(Get.context!, (route) {
      return route.settings.name == showRoute;
    });
  }

  static Divider divider() => const Divider(height: 0.25, thickness: 0.25);
}
