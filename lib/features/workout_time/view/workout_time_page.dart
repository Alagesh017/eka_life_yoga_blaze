// lib/features/workout_time/view/workout_time_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../../widgets/app_bar/profile_flow_app_bar.dart';
import '../../../widgets/buttons/profile_flow_dual_nav.dart';
import '../../../widgets/feedback/eka_toast.dart';
import '../../bmrcalculation/view/bmrcalculation_page.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../controller/workout_time_controller.dart';
import '../../../app/core/config/globals.dart';
import '../service/workout_time_service.dart';

import 'package:flutter/cupertino.dart';

class WorkoutTimePage extends StatelessWidget {
  final double? heightValue;
  final double? weightValue;
  final int? selectedGender;
  final bool isUpdateMode;
  final String? userId;
  final WorkoutTimeController _ctrl;

  WorkoutTimePage({
    super.key,
    this.heightValue,
    this.weightValue,
    this.selectedGender,
    this.isUpdateMode = false,
    this.userId,
  }) : _ctrl = Get.isRegistered<WorkoutTimeController>()
            ? Get.find<WorkoutTimeController>()
            : Get.put(WorkoutTimeController()) {
    if (_ctrl.startTime.value == null || _ctrl.startTime.value!.isEmpty) {
      _ctrl.selectStart('06:00 AM');
    }
    if (_ctrl.endTime.value == null || _ctrl.endTime.value!.isEmpty) {
      _ctrl.selectEnd('07:00 AM');
    }
  }

  double _scale(double w) => (w / 390).clamp(0.82, 1.12).toDouble();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final s = _scale(w);
    final hPad = 20.0 * s;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: const ProfileFlowAppBar(
        showMenu: false,
        showHomeButton: false,
      ),
      body: SafeArea(
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          tween: Tween(begin: 0, end: 1),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 24 * s),
                // ── Header ──
                Text(
                  'When Do You Work Out?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 24 * s,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                SizedBox(height: 8 * s),
                Text(
                  'Choose your preferred yoga session time',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 14 * s,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 32 * s),

                // ── Precise Time Picker ──
                Expanded(
                  child: Center(
                    child: Container(
                      height: 250 * s,
                      margin: EdgeInsets.symmetric(horizontal: 20 * s),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E1E)
                            : const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(24 * s),
                        border: Border.all(
                          color: AppColors.deepTeal.withValues(alpha: 0.2),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: CupertinoTheme(
                        data: CupertinoThemeData(
                          brightness:
                              isDark ? Brightness.dark : Brightness.light,
                          textTheme: CupertinoTextThemeData(
                            dateTimePickerTextStyle: GoogleFonts.poppins(
                              fontSize: 22 * s,
                              fontWeight: FontWeight.w500,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        child: CupertinoDatePicker(
                          mode: CupertinoDatePickerMode.time,
                          initialDateTime: _parseTime(_ctrl.startTime.value),
                          maximumDate: null,
                          minimumDate: null,
                          use24hFormat: false,
                          onDateTimeChanged: (DateTime newTime) {
                            int h = newTime.hour;
                            int m = newTime.minute;
                            String ampm = h < 12 ? 'AM' : 'PM';
                            h = h == 0 ? 12 : (h > 12 ? h - 12 : h);

                            String formattedTime =
                                '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $ampm';
                            _ctrl.selectStart(formattedTime);
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 16 * s),
              ],
            ),
          ),
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: Obx(() => _BottomNextBar(
            scale: s,
            isUpdateMode: isUpdateMode,
            isLoading: _ctrl.isLoading.value,
            onBack: () => Get.back(),
            onNext: () => _onNext(context),
          )),
    );
  }

  /// Helper to convert "06:00 AM" back to a DateTime for the picker
  DateTime _parseTime(String? timeStr) {
    var defaultDate = DateTime(2022, 1, 1, 6, 0); // Default to 6:00 AM
    if (timeStr == null || timeStr.isEmpty) return defaultDate;

    try {
      final parts = timeStr.trim().split(' ');
      if (parts.length != 2) return defaultDate;

      final timeParts = parts[0].split(':');
      if (timeParts.length != 2) return defaultDate;

      int h = int.parse(timeParts[0]);
      int m = int.parse(timeParts[1]);
      String ampm = parts[1].toUpperCase();

      if (ampm == 'PM' && h < 12) h += 12;
      if (ampm == 'AM' && h == 12) h = 0;

      return DateTime(
        defaultDate.year,
        defaultDate.month,
        defaultDate.day,
        h,
        m,
      );
    } catch (_) {
      return defaultDate;
    }
  }

  Future<void> _onNext(BuildContext context) async {
    if (!_ctrl.isValid) {
      EkaToast.show(
        context,
        message: 'Please select your preferred workout time to continue',
        type: EkaToastType.warning,
      );
      return;
    }

    if (isUpdateMode) {
      _ctrl.isLoading.value = true;
      try {
        final userId =
            this.userId ?? Globals.sharedPreferences.getString('email') ?? '';
        if (userId.isEmpty) {
          throw Exception("User ID is missing");
        }

        final service = WorkoutTimeService(
          apiClient: Get.find(),
        );

        final res = await service.updateWorkoutTime(
          userId: userId,
          preferredWorkoutTime:
              '${_ctrl.startTime.value} - ${_ctrl.endTime.value}',
        );

        if (res['status'] == 'success') {
          await _ctrl.persistLocally();

          if (!context.mounted) return;
          EkaToast.show(
            context,
            message: 'Workout time updated successfully!',
            type: EkaToastType.success,
          );
          Get.back();
        } else {
          throw Exception(res['error'] ?? 'Failed to update time');
        }
      } catch (e) {
        if (!context.mounted) return;
        EkaToast.show(
          context,
          message: e.toString(),
          type: EkaToastType.error,
        );
      } finally {
        _ctrl.isLoading.value = false;
      }
      return;
    }

    // Normal Onboarding flow
    await _ctrl.persistLocally();
    await ProfileCompletionProgress.markYogaScheduleComplete();

    if (!context.mounted) return;
    Get.to(
      () => BMRCalculationPage(
        heightValue: heightValue ?? 0.0,
        weightValue: weightValue ?? 0.0,
        selectedGender: selectedGender ?? 0,
      ),
    );
  }
}

// ── Individual Card ──────────────────────────────────────────────────────────

// ── Bottom Next Button ────────────────────────────────────────────────────────

class _BottomNextBar extends StatelessWidget {
  final double scale;
  final bool isUpdateMode;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _BottomNextBar({
    required this.scale,
    required this.isUpdateMode,
    required this.isLoading,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(20 * s, 10 * s, 20 * s, 14 * s),
        decoration: BoxDecoration(
          color: ProfileFlowTheme.pageBackground(context),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: ProfileFlowDualNav(
          padding: EdgeInsets.zero,
          height: 52 * s,
          nextLabel: isUpdateMode ? 'Update' : 'Next',
          onBack: onBack,
          isLoading: isLoading,
          onNext: isLoading ? null : onNext,
        ),
      ),
    );
  }
}
