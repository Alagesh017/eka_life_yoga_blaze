import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../user_profile/controllers/user_profile_controller.dart';
import '../../controller/home_controller.dart';
import '../../view/helpers/home_activity_navigation.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/home_start_today_yoga_opener.dart';
import '../../view/helpers/home_step_tracking_snapshot.dart';
import '../../view/helpers/home_yoga_live_tracking_snapshot.dart';

/// Yoga activity live-tracking card (light / dark).
class HomeYogaLiveTrackingCard extends StatefulWidget {
  const HomeYogaLiveTrackingCard({super.key});

  static const poseAsset = 'assets/home_assets/card_yoga.png';

  /// Fixed layout height for hero overlap (half on hero, half on scroll).
  static const double layoutHeight = 218;

  static double get heroOverlapExtent => layoutHeight / 2;

  @override
  State<HomeYogaLiveTrackingCard> createState() =>
      _HomeYogaLiveTrackingCardState();
}

class _HomeYogaLiveTrackingCardState extends State<HomeYogaLiveTrackingCard> {
  Timer? _tick;
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<HomeController>()) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      final controller = Get.find<HomeController>();
      controller.state.progressRefreshTrigger.value;
      controller.state.selectedRoutineName.value;
      controller.state.routinesByDayId.length;
      if (Get.isRegistered<UserProfileController>()) {
        Get.find<UserProfileController>().userData.value;
      }
      final yogaData = HomeYogaLiveTrackingSnapshot.fromController(controller);
      final stepData = HomeStepTrackingSnapshot.live();
      final pal = _CardPalette.of(context);
      final title = _pageIndex == 0
          ? 'Yoga Activity – Live Tracking'
          : 'Steps – Today';

      return Material(
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: pal.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: pal.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: pal.shadow,
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.monitor_heart_outlined,
                    size: 22,
                    color: pal.title,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: pal.title,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  _EndSessionButton(
                    palette: pal,
                    label: _pageIndex == 0 ? 'End Session' : 'Open Steps',
                    onPressed: () => _onHeaderAction(context, yogaData),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 132,
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _pageIndex = i),
                  children: [
                    _YogaActivityPage(
                      palette: pal,
                      data: yogaData,
                    ),
                    _StepsActivityPage(
                      palette: pal,
                      data: stepData,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(2, (i) {
                  final active = i == _pageIndex;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (_pageIndex == i) return;
                      _pageController.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: active ? 8 : 6,
                        height: active ? 8 : 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? pal.dotActive : pal.dotInactive,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _onHeaderAction(
    BuildContext context,
    HomeYogaLiveTrackingSnapshot data,
  ) async {
    if (_pageIndex == 1) {
      HomeActivityNavigation.openSteps(context);
      return;
    }
    if (data.isLiveSession) {
      HomeActivityNavigation.openActivity(context);
      return;
    }
    await HomeStartTodayYogaOpener.open(context);
  }
}

class _YogaActivityPage extends StatelessWidget {
  const _YogaActivityPage({
    required this.palette,
    required this.data,
  });

  final _CardPalette palette;
  final HomeYogaLiveTrackingSnapshot data;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 34,
          child: Image.asset(
            HomeYogaLiveTrackingCard.poseAsset,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            errorBuilder: (_, __, ___) => Icon(
              Icons.self_improvement,
              size: 72,
              color: palette.muted,
            ),
          ),
        ),
        Expanded(
          flex: 40,
          child: _SessionRing(
            palette: palette,
            progress: data.sessionProgress,
            timerText: HomeYogaLiveTrackingSnapshot.formatDuration(
              data.elapsedSeconds,
            ),
            poseLabel: 'Hold time',
            centerIcon: Icons.self_improvement_rounded,
          ),
        ),
        Container(
          width: 1,
          height: 72,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          color: palette.divider,
        ),
        Expanded(
          flex: 26,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetricRow(
                icon: Icons.local_fire_department_rounded,
                iconColor: const Color(0xFFE85D4C),
                label: '${data.yogaKcal} kcal',
                textColor: palette.metric,
              ),
              const SizedBox(height: 14),
              _MetricRow(
                icon: Icons.monitor_weight_outlined,
                iconColor: AppColors.deepIndigo,
                label: 'BMI ${data.bmiLabel}',
                textColor: palette.metric,
              ),
              const SizedBox(height: 10),
              _MetricRow(
                icon: Icons.bolt_rounded,
                iconColor: const Color(0xFF5C6B8A),
                label: data.bmrLabel,
                textColor: palette.metric,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepsActivityPage extends StatelessWidget {
  const _StepsActivityPage({
    required this.palette,
    required this.data,
  });

  final _CardPalette palette;
  final HomeStepTrackingSnapshot data;

  @override
  Widget build(BuildContext context) {
    final stepsLabel = data.steps.toString();
    final distance =
        data.distanceKm < 0.1 ? '<0.1 km' : '${data.distanceKm.toStringAsFixed(1)} km';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 34,
          child: Center(
            child: Icon(
              Icons.directions_walk_rounded,
              size: 72,
              color: palette.ringActive.withValues(alpha: 0.85),
            ),
          ),
        ),
        Expanded(
          flex: 40,
          child: _SessionRing(
            palette: palette,
            progress: data.progress,
            timerText: stepsLabel,
            poseLabel: 'Goal ${data.goal}',
            centerIcon: Icons.directions_run_rounded,
          ),
        ),
        Container(
          width: 1,
          height: 72,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          color: palette.divider,
        ),
        Expanded(
          flex: 26,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetricRow(
                icon: Icons.local_fire_department_rounded,
                iconColor: const Color(0xFFE85D4C),
                label: '${data.stepKcal} kcal',
                textColor: palette.metric,
              ),
              const SizedBox(height: 14),
              _MetricRow(
                icon: Icons.route_rounded,
                iconColor: AppColors.deepIndigo,
                label: distance,
                textColor: palette.metric,
              ),
              const SizedBox(height: 10),
              _MetricRow(
                icon: Icons.timer_outlined,
                iconColor: const Color(0xFF5C6B8A),
                label: '${data.activeMinutes} min active',
                textColor: palette.metric,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EndSessionButton extends StatelessWidget {
  const _EndSessionButton({
    required this.palette,
    required this.onPressed,
    this.label = 'End Session',
  });

  final _CardPalette palette;
  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.endBtnBg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                label == 'End Session'
                    ? Icons.stop_rounded
                    : Icons.open_in_new_rounded,
                size: 14,
                color: palette.endBtnFg,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: palette.endBtnFg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionRing extends StatelessWidget {
  const _SessionRing({
    required this.palette,
    required this.progress,
    required this.timerText,
    required this.poseLabel,
    this.centerIcon = Icons.self_improvement_rounded,
  });

  final _CardPalette palette;
  final double progress;
  final String timerText;
  final String poseLabel;
  final IconData centerIcon;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress,
          track: palette.ringTrack,
          active: palette.ringActive,
          stroke: 7,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                centerIcon,
                size: 18,
                color: palette.ringActive,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  timerText,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.timer,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                poseLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: palette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.textColor,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.active,
    required this.stroke,
  });

  final double progress;
  final Color track;
  final Color active;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = active
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 6.28318, false, trackPaint);
    canvas.drawArc(
      rect,
      -1.5708,
      6.28318 * progress.clamp(0.0, 1.0),
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _CardPalette {
  const _CardPalette({
    required this.cardBg,
    required this.border,
    required this.shadow,
    required this.title,
    required this.metric,
    required this.timer,
    required this.muted,
    required this.divider,
    required this.endBtnBg,
    required this.endBtnFg,
    required this.ringTrack,
    required this.ringActive,
    required this.dotActive,
    required this.dotInactive,
  });

  final Color cardBg;
  final Color border;
  final Color shadow;
  final Color title;
  final Color metric;
  final Color timer;
  final Color muted;
  final Color divider;
  final Color endBtnBg;
  final Color endBtnFg;
  final Color ringTrack;
  final Color ringActive;
  final Color dotActive;
  final Color dotInactive;

  factory _CardPalette.of(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    if (dark) {
      return _CardPalette(
        cardBg: const Color(0xFF12151C),
        border: AppColors.white.withValues(alpha: 0.08),
        shadow: Colors.black.withValues(alpha: 0.45),
        title: AppColors.white,
        metric: AppColors.white.withValues(alpha: 0.92),
        timer: AppColors.white,
        muted: AppColors.white.withValues(alpha: 0.62),
        divider: AppColors.white.withValues(alpha: 0.12),
        endBtnBg: AppColors.deepIndigo,
        endBtnFg: AppColors.white,
        ringTrack: AppColors.white.withValues(alpha: 0.14),
        ringActive: AppColors.tealCyan,
        dotActive: AppColors.tealCyan,
        dotInactive: AppColors.white.withValues(alpha: 0.22),
      );
    }
    return _CardPalette(
      cardBg: AppColors.white,
      border: AppColors.deepIndigo.withValues(alpha: 0.1),
      shadow: Colors.black.withValues(alpha: 0.08),
      title: const Color(0xFF1D2E4D),
      metric: const Color(0xFF1D2E4D),
      timer: const Color(0xFF0D1524),
      muted: const Color(0xFF5C6B8A),
      divider: const Color(0xFFE2E6EC),
      endBtnBg: AppColors.deepIndigo,
      endBtnFg: AppColors.white,
      ringTrack: const Color(0xFFE4E8EE),
      ringActive: AppColors.deepIndigo,
      dotActive: AppColors.deepIndigo,
      dotInactive: const Color(0xFFD0D5DD),
    );
  }
}