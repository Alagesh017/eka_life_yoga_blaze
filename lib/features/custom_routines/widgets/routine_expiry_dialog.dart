import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../app/core/config/globals.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/service/routine_expiry_service.dart';
import '../controller/routines_controller.dart';

class RoutineExpiryDialogController extends GetxController {
  final isExtending = false.obs;
}

class RoutineExpiryDialog extends StatelessWidget {
  final String routineName;
  final int daysRemaining;
  final DateTime endDate;
  final dynamic routineId;
  final VoidCallback? onExploreRoutines;
  final bool isExpired;
  final bool allowExtend;

  RoutineExpiryDialog({
    super.key,
    required this.routineName,
    required this.daysRemaining,
    required this.endDate,
    required this.routineId,
    this.onExploreRoutines,
    this.isExpired = false,
    this.allowExtend = true,
  });

  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');

  RoutineExpiryDialogController get _ctrl =>
      Get.isRegistered<RoutineExpiryDialogController>(tag: '$routineId')
          ? Get.find<RoutineExpiryDialogController>(tag: '$routineId')
          : Get.put(RoutineExpiryDialogController(), tag: '$routineId');

  String get _title {
    if (daysRemaining < 0) return 'Routine Completed';
    if (daysRemaining == 0) return 'Last Day';
    return 'Routine Ending Soon';
  }

  Future<void> _showExtendDatePicker(BuildContext context) async {
    final minDate = endDate.add(const Duration(days: 1));
    final defaultDate = endDate.add(const Duration(days: 30));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: defaultDate,
      firstDate: minDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate != null && context.mounted) {
      await _extendRoutine(context, pickedDate);
    }
  }

  Future<void> _extendRoutine(BuildContext context, DateTime newEndDate) async {
    _ctrl.isExtending.value = true;
    try {
      final parsedId =
          routineId is int ? routineId : int.tryParse(routineId.toString());
      if (parsedId == null) return;
      final controller = Get.isRegistered<RoutinesController>()
          ? Get.find<RoutinesController>()
          : Get.put(RoutinesController());
      final success = await controller.extendRoutineEndDate(
        parsedId,
        _dateFormat.format(newEndDate),
        context,
      );
      if (success) {
        await RoutineExpiryService.clearDismissal();
        if (context.mounted) Navigator.of(context).pop(true);
      }
    } finally {
      _ctrl.isExtending.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              tween: Tween(begin: 0.9, end: 1.0),
              builder: (context, value, child) =>
                  Transform.scale(scale: value, child: child),
              child: const Icon(Icons.notifications_active_rounded,
                  color: AppColors.teal600, size: 56),
            ),
            const SizedBox(height: 12),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.headerColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your routine "$routineName" ends on ${endDate.day}/${endDate.month}/${endDate.year}',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: AppColors.secondaryTextColor),
            ),
            if (allowExtend) ...[
              const SizedBox(height: 18),
              Obx(
                () => SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _ctrl.isExtending.value
                        ? null
                        : () => _showExtendDatePicker(context),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange),
                    child: _ctrl.isExtending.value
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.white),
                          )
                        : const Text('Extend Routine'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ] else
              const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (isExpired || daysRemaining < 0) {
                    await RoutineExpiryService.clearExpiredRoutine(routineId);
                  }
                  if (context.mounted) Navigator.of(context).pop();
                  onExploreRoutines?.call();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryButtonColor,
                  foregroundColor: AppColors.white,
                ),
                child: const Text('Explore New Routines'),
              ),
            ),
            if (!isExpired) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: () async {
                  final dismissId = routineId is int
                      ? routineId
                      : int.tryParse(routineId.toString()) ?? 0;
                  await Globals.sharedPreferences.setInt(
                    RoutineExpiryService.dismissedRoutineKey,
                    dismissId,
                  );
                  await Globals.sharedPreferences.setString(
                    '${RoutineExpiryService.dismissedRoutineKey}_time',
                    DateTime.now().toIso8601String(),
                  );
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: const Text('Remind Me Later'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
