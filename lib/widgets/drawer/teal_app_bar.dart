import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../features/home_screen/view/helpers/home_screen_theme.dart';
import '../../styles/themes/app_colors.dart';

PreferredSizeWidget buildTealAppBar({
  required BuildContext context,
  required String title,
  required Future<void> Function() onRefresh,
  String snackbarTitle = 'Refreshing',
  String snackbarMessage = 'Updating...',
}) {
  final fg = HomeScreenTheme.appBarChromeForeground(context);
  return AppBar(
    title: Text(
      title,
      style: GoogleFonts.poppins(
        fontWeight: FontWeight.bold,
        color: fg,
        fontSize: 18,
      ),
    ),
    backgroundColor: HomeScreenTheme.appBarSolidFill(context),
    surfaceTintColor: AppColors.transparent,
    elevation: 0,
    iconTheme: IconThemeData(color: fg),
    systemOverlayStyle: HomeScreenTheme.systemUiOverlay(context),
    actions: [
      IconButton(
        icon: Icon(Icons.refresh_rounded, color: fg),
        onPressed: () async {
          await onRefresh();
          Get.snackbar(
            snackbarTitle,
            snackbarMessage,
            backgroundColor: AppColors.primaryColor,
            colorText: AppColors.white,
            snackPosition: SnackPosition.TOP,
            duration: const Duration(seconds: 1),
          );
        },
      ),
    ],
  );
}
