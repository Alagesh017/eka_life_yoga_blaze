import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../../workout_time/controller/workout_time_controller.dart';

class WorkoutTimeRangeSection extends StatelessWidget {
  const WorkoutTimeRangeSection({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final ctrl = Get.find<WorkoutTimeController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Yoga session time',
          style: GoogleFonts.poppins(
            fontSize: 13 * s,
            fontWeight: FontWeight.w600,
            color: ProfileFlowTheme.headingText(context),
          ),
        ),
        SizedBox(height: 6 * s),
        Text(
          'Pick when your practice starts and ends',
          style: GoogleFonts.poppins(
            fontSize: 11.5 * s,
            color: ProfileFlowTheme.mutedText(context),
          ),
        ),
        SizedBox(height: 10 * s),
        Obx(
          () => Row(
            children: [
              Expanded(
                child: _TimePickerColumn(
                  label: 'Start',
                  time: ctrl.startTime.value,
                  isDark: isDark,
                  scale: s,
                  onChanged: ctrl.selectStart,
                ),
              ),
              SizedBox(width: 10 * s),
              Expanded(
                child: _TimePickerColumn(
                  label: 'End',
                  time: ctrl.endTime.value,
                  isDark: isDark,
                  scale: s,
                  onChanged: ctrl.selectEnd,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimePickerColumn extends StatelessWidget {
  const _TimePickerColumn({
    required this.label,
    required this.time,
    required this.isDark,
    required this.scale,
    required this.onChanged,
  });

  final String label;
  final String? time;
  final bool isDark;
  final double scale;
  final void Function(String) onChanged;

  DateTime _parse(String? timeStr) {
    const base = 2022;
    if (timeStr == null || timeStr.isEmpty) {
      return DateTime(base, 1, 1, 6, 0);
    }
    try {
      final parts = timeStr.trim().split(' ');
      if (parts.length != 2) return DateTime(base, 1, 1, 6, 0);
      final timeParts = parts[0].split(':');
      int h = int.parse(timeParts[0]);
      final m = int.parse(timeParts[1]);
      final ampm = parts[1].toUpperCase();
      if (ampm == 'PM' && h < 12) h += 12;
      if (ampm == 'AM' && h == 12) h = 0;
      return DateTime(base, 1, 1, h, m);
    } catch (_) {
      return DateTime(base, 1, 1, 6, 0);
    }
  }

  String _format(DateTime d) {
    var h = d.hour;
    final m = d.minute;
    final ampm = h < 12 ? 'AM' : 'PM';
    h = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 12 * s,
            fontWeight: FontWeight.w600,
            color: ProfileFlowTheme.mutedText(context),
          ),
        ),
        SizedBox(height: 6 * s),
        Container(
          height: 130 * s,
          decoration: BoxDecoration(
            color: ProfileFlowTheme.cardSurface(context),
            borderRadius: BorderRadius.circular(16 * s),
            border: Border.all(color: ProfileFlowTheme.border(context)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15 * s),
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: isDark ? Brightness.dark : Brightness.light,
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: GoogleFonts.poppins(
                    fontSize: 16 * s,
                    fontWeight: FontWeight.w600,
                    color: ProfileFlowTheme.headingText(context),
                  ),
                ),
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: _parse(time),
                use24hFormat: false,
                onDateTimeChanged: (d) => onChanged(_format(d)),
              ),
            ),
          ),
        ),
        SizedBox(height: 4 * s),
        Text(
          time ?? '—',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 11 * s,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryColor,
          ),
        ),
      ],
    );
  }
}