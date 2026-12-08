// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/common/utils/app_dialog.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../styles/themes/app_colors.dart';
import 'exit_modal.dart';


Future<bool?> showExitConfirmationDialog(BuildContext context) async {
  return await showAppDialog<bool>(
        context: context,
        barrierColor: AppColors.black60,
        builder: (buildContext) {
          final scheme = ColorScheme.fromSeed(
            seedColor: AppColors.primaryColor,
            brightness: Brightness.light,
          );
          return Center(
            child: Hero(
              tag: 'exit-dialog',
              child: Material(
                color: AppColors.transparent,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: scheme,
                    dividerColor: AppColors.transparent,
                  ),
                  child: ExitModal(
                    onStay: () => Navigator.of(context).pop(false),
                    onExit: () async {
                      await Globals.sharedPreferences.setBool('isLoggedIn', true);
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop(true);
                      }
                      await Future.delayed(const Duration(milliseconds: 100));
                      SystemNavigator.pop();
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ) ??
      false;
}
