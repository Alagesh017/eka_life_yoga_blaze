// lib/features/yoga/widgets/calendar_sheet.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../../../styles/themes/app_button_theme.dart';
import '../../../../styles/themes/app_colors.dart';
import '../helpers/activity_page_theme.dart';

class CalendarSheet extends StatefulWidget {
  final DateTime firstDay;
  final DateTime lastDay;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Set<DateTime> highlightDates;
  final List<dynamic> Function(DateTime) eventLoader;
  final void Function(DateTime selected, DateTime focused) onSelect;

  const CalendarSheet({
    super.key,
    required this.firstDay,
    required this.lastDay,
    required this.focusedDay,
    required this.selectedDay,
    required this.highlightDates,
    required this.eventLoader,
    required this.onSelect,
  });

  @override
  State<CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<CalendarSheet> {
  late final Rx<DateTime> _focused;
  late final Rxn<DateTime> _selected;

  @override
  void initState() {
    super.initState();
    _focused = widget.focusedDay.obs;
    _selected = Rxn<DateTime>(widget.selectedDay);
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _selectToday() {
    final now = DateTime.now();
    final key = DateTime(now.year, now.month, now.day);
    _selected.value = key;
    _focused.value = key;
    widget.onSelect(key, key);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = ActivityPageTheme.detailPrimary(context);
    return Obx(() {
      final monthLabel = DateFormat('MMMM yyyy').format(_focused.value);

      Widget iconBtn(IconData icon, VoidCallback onPressed, String tip) {
        return IconButton(
          tooltip: tip,
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          visualDensity: VisualDensity.compact,
        );
      }

      final monthControls = OverflowBar(
        spacing: 6,
        overflowSpacing: 6,
        alignment: MainAxisAlignment.end,
        children: [
          iconBtn(Icons.chevron_left, () {
            _focused.value =
                DateTime(_focused.value.year, _focused.value.month - 1, 1);
          }, "Previous month"),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  monthLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: ActivityPageTheme.headingText(context),
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          iconBtn(Icons.chevron_right, () {
            _focused.value =
                DateTime(_focused.value.year, _focused.value.month + 1, 1);
          }, "Next month"),
        ],
      );

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ActivityPageTheme.subtleText(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, c) {
                  final narrow = c.maxWidth < 360;
                  if (narrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_month,
                                color: primaryColor, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Select a date",
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: ActivityPageTheme.headingText(context),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                            alignment: Alignment.centerRight,
                            child: monthControls),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Icon(Icons.calendar_month, color: primaryColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Select a date",
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: ActivityPageTheme.headingText(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: monthControls),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _legendDot(color: primaryColor.withValues(alpha: 0.12)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      "Contains data",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: ActivityPageTheme.mutedText(context),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _selectToday,
                    icon: const Icon(Icons.today, size: 18),
                    label: Text(
                      "Today",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TableCalendar(
                firstDay: widget.firstDay,
                lastDay: widget.lastDay,
                focusedDay: _focused.value,
                calendarFormat: CalendarFormat.month,
                startingDayOfWeek: StartingDayOfWeek.monday,
                selectedDayPredicate: (day) => _isSameDay(_selected.value, day),
                onPageChanged: (fd) => _focused.value = fd,
                eventLoader: widget.eventLoader,
                onDaySelected: (selected, focused) {
                  _selected.value = selected;
                  _focused.value = focused;
                  widget.onSelect(selected, focused);
                },
                calendarStyle: CalendarStyle(
                  isTodayHighlighted: true,
                  selectedDecoration: BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  outsideDaysVisible: false,
                  weekendTextStyle: GoogleFonts.poppins(
                    color: AppColors.red300,
                    fontWeight: FontWeight.w600,
                  ),
                  defaultTextStyle: GoogleFonts.poppins(
                    color: ActivityPageTheme.mutedText(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  leftChevronVisible: false,
                  rightChevronVisible: false,
                  titleTextFormatter: (date, locale) => "",
                ),
                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (context, day, focused) {
                    final k = DateTime(day.year, day.month, day.day);
                    final hasData = widget.highlightDates.contains(k);
                    final isSel = _isSameDay(_selected.value, day);
                    final isToday = _isSameDay(DateTime.now(), day);

                    final bg = isSel
                        ? primaryColor
                        : (isToday
                            ? primaryColor.withValues(alpha: 0.18)
                            : (hasData
                                ? primaryColor.withValues(alpha: 0.12)
                                : null));
                    final fg = isSel
                        ? AppColors.white
                        : (hasData
                            ? primaryColor
                            : ActivityPageTheme.mutedText(context));

                    return Container(
                      alignment: Alignment.center,
                      decoration:
                          BoxDecoration(color: bg, shape: BoxShape.circle),
                      child: Text(
                        '${day.day}',
                        style: GoogleFonts.poppins(
                          color: fg,
                          fontWeight:
                              isSel ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                  outsideBuilder: (context, day, focused) {
                    return Center(
                      child: Text(
                        '${day.day}',
                        style: GoogleFonts.poppins(
                          color: ActivityPageTheme.subtleText(context),
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                  markerBuilder: (context, day, events) {
                    if (events.isEmpty) return const SizedBox.shrink();
                    return Positioned(
                      bottom: 4,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: ActivityPageTheme.bodyText(context),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              AppButtonTheme.sheetDualIconActions(
                context: context,
                onSecondary: () => _selected.value = null,
                onPrimary: () {
                  final sel = _selected.value ?? _focused.value;
                  widget.onSelect(sel, _focused.value);
                },
                secondaryLabel: 'Clear',
                primaryLabel: 'Apply',
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _legendDot({required Color color}) {
    return Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}
