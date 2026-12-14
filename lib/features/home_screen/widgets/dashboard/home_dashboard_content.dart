import 'package:flutter/material.dart';

import '../../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../../styles/themes/app_colors.dart';
import 'home_activity_quick_access_row.dart';
import 'home_daily_metrics_card.dart';
import 'home_dual_leaderboard_section.dart';
import 'home_hero_panel.dart';
import 'home_weekly_activity_section.dart';
import 'home_yoga_live_tracking_card.dart';

/// Shared horizontal inset for home dashboard sections.
abstract final class HomeDashboardContentAlign {
  static const double horizontal = 16;
}

/// Fixed hero height (top ~35% of screen).
abstract final class HomeHeroLayout {
  static const double heightFraction = 0.35;

  static double panelHeight(BuildContext context) {
    return MediaQuery.sizeOf(context).height * heightFraction;
  }

  static double liveCardOverlap(BuildContext context) {
    return HomeYogaLiveTrackingCard.heroOverlapExtent;
  }

  /// Nudges the fixed carousel slightly higher onto the hero.
  static const double liveCardVerticalLift = 28;

  /// Gap between the fixed carousel and the first scroll section.
  static const double liveCardBottomGap = 14;

  /// Top offset for the hero-spanning live card (matches prior overlap layout).
  static double liveCardTop(BuildContext context) {
    final heroHeight = panelHeight(context);
    final cardOverlap = liveCardOverlap(context);
    return heroHeight - cardOverlap + 4 - liveCardVerticalLift;
  }

  static double scrollTopInsetBelowHero(BuildContext context) {
    final cardOverlap = liveCardOverlap(context);
    return cardOverlap + 2 - liveCardVerticalLift + liveCardBottomGap;
  }
}

class HomeDashboardContent extends StatelessWidget {
  const HomeDashboardContent({
    super.key,
    required this.userName,
    required this.avatarAsset,
    required this.loadingRoutine,
    required this.hasRoutine,
    this.routineName,
    this.routineLevel,
    required this.programLocked,
    required this.onChangeRoutine,
    this.onStartTodayYoga,
    this.onSelectRoutine,
    this.yogaSection,
    this.onRefresh,
  });

  final String userName;
  final String avatarAsset;
  final bool loadingRoutine;
  final bool hasRoutine;
  final String? routineName;
  final String? routineLevel;
  final bool programLocked;
  final VoidCallback onChangeRoutine;
  final VoidCallback? onStartTodayYoga;
  final VoidCallback? onSelectRoutine;
  final Widget? yogaSection;
  final Future<void> Function()? onRefresh;

  static const _hPad = 16.0;

  @override
  Widget build(BuildContext context) {
    final displayName = userName.trim().isEmpty ? 'Yogi' : userName.trim();
    final bottomPad = FeatureShellScrollPadding.list(context).bottom;
    final heroHeight = HomeHeroLayout.panelHeight(context);
    final cardTop = HomeHeroLayout.liveCardTop(context);

    final scrollBody = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(
        top: HomeHeroLayout.scrollTopInsetBelowHero(context),
        bottom: bottomPad,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(_hPad, 8, _hPad, 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: const HomeActivityQuickAccessRow(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(_hPad, 0, _hPad, 8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: const HomeDailyMetricsCard(),
              ),
            ),
          ),
          const HomeWeeklyActivitySection(edgeInset: false),
          Padding(
            padding: const EdgeInsets.fromLTRB(_hPad, 12, _hPad, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: const HomeDualLeaderboardSection(),
              ),
            ),
          ),
        ],
      ),
    );

    final scrollChild = onRefresh != null
        ? RefreshIndicator(
            onRefresh: onRefresh!,
            color: AppColors.primaryColor,
            child: scrollBody,
          )
        : scrollBody;

    final heroProps = (
      displayName: displayName,
      avatarAsset: avatarAsset,
      loadingRoutine: loadingRoutine,
      hasRoutine: hasRoutine,
      onStartTodayYoga: onStartTodayYoga,
      onSelectRoutine: onSelectRoutine,
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: heroHeight,
              child: HomeHeroPanel(
                displayName: heroProps.displayName,
                avatarAsset: heroProps.avatarAsset,
                loadingRoutine: heroProps.loadingRoutine,
                hasRoutine: heroProps.hasRoutine,
                onStartTodayYoga: heroProps.onStartTodayYoga,
                onSelectRoutine: heroProps.onSelectRoutine,
                layer: HomeHeroLayer.backgroundOnly,
              ),
            ),
            Expanded(child: scrollChild),
          ],
        ),
        Positioned(
          top: cardTop,
          left: _hPad,
          right: _hPad,
          child: Material(
            color: Colors.transparent,
            elevation: 14,
            shadowColor: Colors.black.withValues(alpha: 0.28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: const HomeYogaLiveTrackingCard(),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: heroHeight,
          child: HomeHeroPanel(
            displayName: heroProps.displayName,
            avatarAsset: heroProps.avatarAsset,
            loadingRoutine: heroProps.loadingRoutine,
            hasRoutine: heroProps.hasRoutine,
            onStartTodayYoga: heroProps.onStartTodayYoga,
            onSelectRoutine: heroProps.onSelectRoutine,
            layer: HomeHeroLayer.foregroundOnly,
          ),
        ),
      ],
    );
  }
}