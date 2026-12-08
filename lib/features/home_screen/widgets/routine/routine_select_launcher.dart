// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import 'routine_select_modal.dart';
import '../../model/yoga_routine.dart';

Future<int?> _readSelectedRoutineId() async {
  final ids = <int?>[
    Globals.sharedPreferences.getInt('selected_routine'),
    Globals.sharedPreferences.getInt('selectedRoutineId'),
    Globals.sharedPreferences.getInt('selected_routine_id'),
  ];
  return ids.firstWhere((v) => v != null && v > 0, orElse: () => null);
}

Future<bool> showRoutineSelectIfNoSelection(
  BuildContext context, {
  required String routinesEndpoint,
  required String yogaDetailsEndpoint,
  required ValueChanged<YogaRoutine> onSelected,
  bool useBottomSheet = false,
}) async {
  final selected = await _readSelectedRoutineId();
  if (selected != null) {
    return false;
  }

  if (useBottomSheet) {
    final cs = Theme.of(context).colorScheme;
    await showAppModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => BottomSheetSafeBody(
        child: RoutineSelectModal(
          routinesEndpoint: routinesEndpoint,
          yogaDetailsEndpoint: yogaDetailsEndpoint,
          onSelected: onSelected,
        ),
      ),
    );
  } else {
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: AppColors.transparent,
        child: RoutineSelectModal(
          routinesEndpoint: routinesEndpoint,
          yogaDetailsEndpoint: yogaDetailsEndpoint,
          onSelected: onSelected,
        ),
      ),
    );
  }
  return true;
}
