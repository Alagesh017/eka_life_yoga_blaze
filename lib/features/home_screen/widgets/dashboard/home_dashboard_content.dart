import 'package:flutter/material.dart';

import '../../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import 'home_routine_strip.dart';
import 'home_today_yoga_carousel.dart';
import 'home_welcome_card.dart';

class HomeDashboardContent extends StatelessWidget {
  const HomeDashboardContent({
    super.key,
    required this.userName,
    required this.loadingRoutine,
    required this.hasRoutine,
    this.routineName,
    this.routineLevel,
    required this.programLocked,
    required this.onChangeRoutine,
    this.onStartTodayYoga,
    this.onSelectRoutine,
  });

  final String userName;
  final bool loadingRoutine;
  final bool hasRoutine;
  final String? routineName;
  final String? routineLevel;
  final bool programLocked;
  final VoidCallback onChangeRoutine;
  final VoidCallback? onStartTodayYoga;
  final VoidCallback? onSelectRoutine;

  @override
  Widget build(BuildContext context) {
    final displayName = userName.trim().isEmpty ? 'Yogi' : userName.trim();

    return SingleChildScrollView(
      padding: FeatureShellScrollPadding.list(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeWelcomeCard(name: displayName),
          HomeRoutineStrip(
            loading: loadingRoutine,
            hasRoutine: hasRoutine,
            routineName: routineName,
            routineLevel: routineLevel,
            onChangeRoutine: onChangeRoutine,
            programLocked: programLocked,
          ),
          HomeTodayYogaCarousel(
            hasRoutine: hasRoutine,
            onStartTodayYoga: onStartTodayYoga,
            onSelectRoutine: onSelectRoutine,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}