import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../../../features/subscription/controller/subscription_controller.dart';
import '../../../widgets/pro_gate.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../controller/leaderboard_controller.dart';
import '../services/leaderboard_service.dart';
import '../widgets/leaderboard_calories_chart.dart';
import '../widgets/static_background.dart';
import '../widgets/podium_widget.dart';
import '../widgets/player_list_item.dart';

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key});

  LeaderboardController get controller =>
      Get.isRegistered<LeaderboardController>()
          ? Get.find<LeaderboardController>()
          : Get.put(
              LeaderboardController(Get.find<LeaderboardService>()),
            );

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final double baseTextSize = (screenWidth * 0.04).clamp(15.0, 17.0);

    final pageBg = HomeScreenTheme.pageBackground(context);
    final bgAccent = HomeScreenTheme.isDark(context)
        ? const Color(0xFF1A2E2D)
        : AppColors.teal100;

    return Scaffold(
      backgroundColor: pageBg,
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.transparent,
        surfaceTintColor: AppColors.transparent,
        iconTheme: const IconThemeData(color: AppColors.white),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: HomeScreenTheme.brandGradient(context),
          ),
        ),
        title: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Leaderboard',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.white,
                ),
              ),
              Text(
                controller.scopeTitle,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Obx(() {
        final isLoading = controller.isLoading.value;
        final hasData = controller.leaderboardData.isNotEmpty;

        return Stack(
          children: [
            Positioned.fill(
              child: StaticBackground(
                color1: pageBg,
                color2: bgAccent,
              ),
            ),
            if (isLoading && !hasData)
              _buildLeaderboardShimmer(context, screenWidth)
            else
              _buildLeaderboardContent(context, screenWidth, baseTextSize),
            if (!isLoading && hasData)
              Positioned(
                top: 16,
                right: 16,
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, scale, child) {
                    return Transform.scale(
                      scale: scale,
                      child: child,
                    );
                  },
                  child: _buildRankBadge(),
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildLeaderboardContent(
    BuildContext context,
    double screenWidth,
    double baseTextSize,
  ) {
    if (controller.leaderboardData.isEmpty) {
      return RefreshIndicator.adaptive(
        onRefresh: () => controller.refreshFromPull(),
        color: AppColors.primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: _buildEmptyState(context, screenWidth),
          ),
        ),
      );
    }

    final allPlayers = controller.leaderboardData;
    final topThree = allPlayers.take(3).toList();
    final others = allPlayers.skip(3).toList();

    return RefreshIndicator.adaptive(
        onRefresh: () => controller.refreshFromPull(),
        color: AppColors.primaryColor,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildScopeHeader(context)),
            if (allPlayers.isNotEmpty)
              SliverToBoxAdapter(
                child: LeaderboardCaloriesChart(players: allPlayers),
              ),
            if (topThree.isNotEmpty)
              SliverToBoxAdapter(
                child: PodiumWidget(
                  topThree: topThree,
                  currentUserId: controller.currentUserId.value,
                  screenWidth: screenWidth,
                ),
              ),
            if (SubscriptionController.hasFeature('leaderboard'))
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  screenWidth * 0.04,
                  screenWidth * 0.02,
                  screenWidth * 0.04,
                  screenWidth * 0.25,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final player = others[index];
                      final isCurrentUser =
                          player['userId'] == controller.currentUserId.value;
                      return PlayerListItem(
                        key: ValueKey('player-${player['userId']}-$index'),
                        player: player,
                        isCurrentUser: isCurrentUser,
                        baseTextSize: baseTextSize,
                        screenWidth: screenWidth,
                      );
                    },
                    childCount: others.length,
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: _LeaderboardPaywall(
                  screenWidth: screenWidth,
                  samplePlayers: others.take(4).toList(),
                  baseTextSize: baseTextSize,
                ),
              ),
          ],
        ),
    );
  }

  Widget _buildScopeHeader(BuildContext context) {
    return Obx(
      () => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              controller.scopeSubtitle,
              style: GoogleFonts.poppins(
                fontSize: 13,
                height: 1.35,
                color: HomeScreenTheme.mutedText(context),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(
                  context,
                  Icons.calendar_today_rounded,
                  'Today · ${controller.selectedDate.value}',
                ),
                _chip(
                  context,
                  controller.boardScope.value == 'org'
                      ? Icons.groups_rounded
                      : Icons.public_rounded,
                  controller.boardScope.value == 'org'
                      ? 'Organization'
                      : 'Community',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeScreenTheme.border(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: HomeScreenTheme.tabSelected(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: HomeScreenTheme.bodyText(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, double screenWidth) {
      return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, animValue, child) {
          return Transform.translate(
            offset: Offset(0, 20 * (1 - animValue)),
            child: Opacity(
              opacity: animValue,
              child: child,
            ),
          );
        },
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.1,
              vertical: 24,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.teal100.withValues(alpha: 0.3),
                        AppColors.teal200.withValues(alpha: 0.2),
                      ],
                    ),
                  ),
                  child: Icon(
                    Icons.emoji_events_outlined,
                    color: HomeScreenTheme.tabSelected(context),
                    size: screenWidth * 0.18,
                  ),
                ),
                SizedBox(height: screenWidth * 0.06),
                Text(
                  "No Entries Today",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (screenWidth * 0.055).clamp(20.0, 26.0),
                    fontWeight: FontWeight.w800,
                    color: HomeScreenTheme.headingText(context),
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: screenWidth * 0.025),
                Text(
                  controller.boardScope.value == 'org'
                      ? "No one in your organisation has logged yoga today yet. Complete a session to appear here."
                      : "Be the first to set a score on the leaderboard!",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (screenWidth * 0.038).clamp(14.0, 17.0),
                    color: HomeScreenTheme.mutedText(context),
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: screenWidth * 0.08),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.06,
                    vertical: screenWidth * 0.035,
                  ),
                  decoration: BoxDecoration(
                    gradient: HomeScreenTheme.brandGradient(context),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.fitness_center,
                          color: AppColors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Start Your Yoga Journey',
                        style: GoogleFonts.poppins(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: (screenWidth * 0.038).clamp(14.0, 16.0),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }

  Widget _buildLeaderboardShimmer(BuildContext context, double screenWidth) {
    return Shimmer.fromColors(
      baseColor: HomeScreenTheme.shimmerBase(context),
      highlightColor: HomeScreenTheme.shimmerHighlight(context),
      period: const Duration(milliseconds: 1400),
      child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            children: [
              // Podium shimmer
              SizedBox(height: screenWidth * 0.05),
              _PodiumShimmer(screenWidth: screenWidth),

              // List items shimmer
              SizedBox(height: screenWidth * 0.04),
              ...List.generate(
                5,
                (index) => Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.04,
                    vertical: 6,
                  ),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('shimmer-$index'),
                    duration: Duration(milliseconds: 350 + (index * 60)),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, animValue, child) {
                      return Transform.translate(
                        offset: Offset(0, 12 * (1 - animValue)),
                        child: Opacity(
                          opacity: animValue,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Avatar shimmer
                          Container(
                            width: 50,
                            height: 50,
                            decoration: const BoxDecoration(
                              color: AppColors.grey300,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Text lines shimmer
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  height: 14,
                                  width: screenWidth * 0.4,
                                  decoration: BoxDecoration(
                                    color: AppColors.grey300,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 12,
                                  width: screenWidth * 0.25,
                                  decoration: BoxDecoration(
                                    color: AppColors.grey300,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Score shimmer
                          Container(
                            height: 30,
                            width: 60,
                            decoration: BoxDecoration(
                              color: AppColors.grey300,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _buildRankBadge() {
    return Obx(() {
      final currentUserData = controller.leaderboardData.firstWhereOrNull(
          (p) => p['userId'] == controller.currentUserId.value);

      if (currentUserData == null) {
        return const SizedBox.shrink();
      }

      final rank = currentUserData['rank'] as int;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primaryColor, AppColors.teal600],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryColor.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your Rank: ',
              style: GoogleFonts.poppins(
                color: AppColors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '#$rank',
              style: GoogleFonts.poppins(
                color: AppColors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    });
  }
}

// Extracted shimmer widget for podium
class _PodiumShimmer extends StatelessWidget {
  final double screenWidth;

  const _PodiumShimmer({required this.screenWidth});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - animValue)),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
        child: SizedBox(
          height: screenWidth * 0.6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Second place
              _buildPodiumColumn(screenWidth * 0.22, screenWidth * 0.35, 80),
              const SizedBox(width: 12),
              // First place
              _buildPodiumColumn(screenWidth * 0.22, screenWidth * 0.45, 90),
              const SizedBox(width: 12),
              // Third place
              _buildPodiumColumn(screenWidth * 0.22, screenWidth * 0.3, 70),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPodiumColumn(double width, double height, double avatarSize) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Avatar
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: const BoxDecoration(
            color: AppColors.grey300,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 8),
        // Name
        Container(
          width: width * 0.8,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.grey300,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        // Score
        Container(
          width: width * 0.6,
          height: 10,
          decoration: BoxDecoration(
            color: AppColors.grey300,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        // Podium base
        Flexible(
          child: Container(
            width: width,
            height: height,
            decoration: const BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Leaderboard paywall for free users ───────────────────────────────────────

class _LeaderboardPaywall extends StatelessWidget {
  final double screenWidth;
  final List samplePlayers;
  final double baseTextSize;

  const _LeaderboardPaywall({
    required this.screenWidth,
    required this.samplePlayers,
    required this.baseTextSize,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        screenWidth * 0.04,
        screenWidth * 0.02,
        screenWidth * 0.04,
        screenWidth * 0.06,
      ),
      child: Stack(
        children: [
          // Blurred ghost rows
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: IgnorePointer(
              child: Column(
                children: List.generate(
                  samplePlayers.isNotEmpty
                      ? samplePlayers.length.clamp(3, 4)
                      : 4,
                  (i) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.grey200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: AppColors.grey200,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                  height: 12,
                                  width: screenWidth * 0.3,
                                  decoration: BoxDecoration(
                                    color: AppColors.grey300,
                                    borderRadius: BorderRadius.circular(6),
                                  )),
                              const SizedBox(height: 6),
                              Container(
                                  height: 10,
                                  width: screenWidth * 0.18,
                                  decoration: BoxDecoration(
                                    color: AppColors.grey200,
                                    borderRadius: BorderRadius.circular(6),
                                  )),
                            ],
                          ),
                        ),
                        Container(
                          width: 40,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppColors.grey200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Upgrade overlay on top
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.white.withValues(alpha: 0.1),
                    AppColors.white.withValues(alpha: 0.92),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.primaryColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Full Leaderboard is Pro',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.headingColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'See all rankings and compete\nwith users worldwide',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.grey600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      ProUpgradeSheet.show(context, 'leaderboard');
                    },
                    icon: const Icon(Icons.upgrade_rounded, size: 18),
                    label: Text(
                      'Upgrade to Pro',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
