import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../styles/themes/app_button_theme.dart';
import '../helpers/activity_page_theme.dart';

class TimeFilterRow extends StatelessWidget {
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final ValueChanged<TimeOfDay?> onPickedStart;
  final ValueChanged<TimeOfDay?> onPickedEnd;
  final VoidCallback onClear;
  final Color primaryColor;

  const TimeFilterRow({
    super.key,
    required this.startTime,
    required this.endTime,
    required this.onPickedStart,
    required this.onPickedEnd,
    required this.onClear,
    required this.primaryColor,
  });

  String _fmt(TimeOfDay? t) {
    if (t == null) return '--:--';
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    return DateFormat('hh:mm a').format(dt).toLowerCase();
  }

  Future<void> _pick(BuildContext context, {required bool isStart}) async {
    final init =
        isStart ? (startTime ?? TimeOfDay.now()) : (endTime ?? TimeOfDay.now());
    final picked = await showTimePicker(
      context: context,
      initialTime: init,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: TimePickerThemeData(
            hourMinuteTextStyle: const TextStyle(
              fontSize: 52,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
            dialTextStyle: const TextStyle(
              fontSize: 16,
            ),
            helpTextStyle: TextStyle(
              fontSize: 16,
              color: ActivityPageTheme.headingText(context),
            ),
            dayPeriodTextStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            hourMinuteTextColor: ActivityPageTheme.bodyText(context),
            dayPeriodTextColor: ActivityPageTheme.bodyText(context),
          ),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
    if (isStart) {
      onPickedStart(picked);
    } else {
      onPickedEnd(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final fontSize = (screenWidth * 0.028).clamp(10.0, 11.5);

    final chipStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      side: BorderSide(color: primaryColor.withValues(alpha: 0.2)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      foregroundColor: ActivityPageTheme.bodyText(context),
      backgroundColor: ActivityPageTheme.accentSurface(context),
      textStyle: TextStyle(fontSize: fontSize),
    );

    return Row(
      children: [
        Expanded(
          flex: 1,
          child: OutlinedButton.icon(
            onPressed: () => _pick(context, isStart: true),
            icon: Icon(Icons.schedule, size: fontSize + 5),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                "From: ${_fmt(startTime)}",
                style: TextStyle(fontSize: fontSize),
              ),
            ),
            style: chipStyle,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 1,
          child: OutlinedButton.icon(
            onPressed: () => _pick(context, isStart: false),
            icon: Icon(Icons.schedule_outlined, size: fontSize + 5),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                "To: ${_fmt(endTime)}",
                style: TextStyle(fontSize: fontSize),
              ),
            ),
            style: chipStyle,
          ),
        ),
        if (startTime != null || endTime != null) ...[
          const SizedBox(width: 6),
          OutlinedButton(
            onPressed: onClear,
            style: AppButtonTheme.sheetCancelStyle(
              Theme.of(context).brightness,
            ).copyWith(
              minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
              padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            child: const Icon(Icons.clear_rounded, size: 22),
          ),
        ],
      ],
    );
  }
}
