import 'package:flutter/material.dart';
import '../../../../app/common/utils/app_dialog.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../model/yoga_routine.dart';
import 'routine_select_modal.dart';

Future<YogaRoutine?> showRoutineSelectDialog(
  BuildContext context, {
  required String routinesEndpoint,
  required String yogaDetailsEndpoint,
}) {
  return showAppDialog<YogaRoutine>(
    context: context,
    barrierColor: AppColors.black60,
    builder: (buildContext) {
      final parent = Theme.of(context);
      final scheme = ColorScheme.fromSeed(
        seedColor: AppColors.primaryColor,
        brightness: parent.brightness,
      );
      return Center(
        child: Hero(
          tag: 'routine-select-dialog',
          child: Material(
            color: AppColors.transparent,
            child: Theme(
              data: parent.copyWith(
                colorScheme: scheme,
                dividerColor: AppColors.transparent,
              ),
              child: RoutineSelectModal(
                routinesEndpoint: routinesEndpoint,
                yogaDetailsEndpoint: yogaDetailsEndpoint,
                onSelected: (routine) => Navigator.of(context).pop(routine),
              ),
            ),
          ),
        ),
      );
    },
  );
}