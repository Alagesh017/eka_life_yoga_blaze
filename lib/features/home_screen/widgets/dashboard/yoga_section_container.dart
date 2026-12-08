import 'package:flutter/material.dart';

import 'yoga_day_access_card.dart';
import 'yoga_section_states.dart';

class YogaSectionContainer extends StatelessWidget {
  final bool hasDay;
  final bool hasRoutine;
  final bool isRestDay;
  final bool isCurrentDay;
  final bool isLoadingRoutineSchedule;
  final VoidCallback? onOpenTodayRoutine;
  final bool isRoutineAvailable;

  const YogaSectionContainer({
    super.key,
    required this.hasDay,
    required this.hasRoutine,
    this.isRestDay = false,
    required this.isCurrentDay,
    required this.isLoadingRoutineSchedule,
    this.onOpenTodayRoutine,
    this.isRoutineAvailable = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoadingRoutineSchedule && hasRoutine) {
      return const YogaSectionLoadingState();
    }

    if (isRestDay && hasRoutine) {
      return const YogaSectionRestDayState();
    }

    return YogaDayAccessCard(
      isCurrentDay: isCurrentDay && hasDay,
      onTap: isCurrentDay ? onOpenTodayRoutine : null,
      isRoutineAvailable: isRoutineAvailable,
      hasRoutine: hasRoutine,
      hasDay: hasDay,
    );
  }
}
