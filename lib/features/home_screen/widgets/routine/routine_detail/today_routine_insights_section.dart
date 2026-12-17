import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../app/core/config/globals.dart';
import '../../../../../app/core/org/org_membership_prefs.dart';
import '../../../../../app/core/shell/home_shell_controller.dart';
import '../../../../../features/custom_routines/view/create_routine_page.dart';
import '../../../view/helpers/home_routine_select_opener.dart';
import '../../../view/helpers/home_screen_theme.dart';
import 'yoga_pose_grid_layout.dart';

/// Routine name (left) + change action (right).
class TodayRoutineNameChangeRow extends StatelessWidget {
  const TodayRoutineNameChangeRow({
    super.key,
    required this.routineName,
    required this.onChange,
  });

  final String routineName;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final locked = OrgMembershipPrefs.lockMemberProgram;
    final accent = HomeScreenTheme.detailPrimary(context);
    final isDark = HomeScreenTheme.isDark(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        4,
        YogaPoseGridLayout.horizontalPadding,
        10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              routineName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: HomeScreenTheme.bodyText(context),
              ),
            ),
          ),
          if (!locked)
            OutlinedButton.icon(
              onPressed: onChange,
              icon: Icon(Icons.swap_horiz_rounded, size: 18, color: accent),
              label: Text(
                'Change',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.45)),
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Side-by-side gradient cards: today's progress + create custom routine.
class TodayInsightCardsRow extends StatelessWidget {
  const TodayInsightCardsRow({
    super.key,
    required this.completed,
    required this.total,
    this.onCreateCustomRoutine,
  });

  final int completed;
  final int total;
  final VoidCallback? onCreateCustomRoutine;

  static const _cardHeight = 116.0;
  static const _cardVerticalPadding = 24.0; // 12 top + 12 bottom in [_GradientInsightCard]

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
    final ringSize = _cardHeight - _cardVerticalPadding;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        0,
        YogaPoseGridLayout.horizontalPadding,
        10,
      ),
      child: Row(
        children: [
          Expanded(
            child: _GradientInsightCard(
              height: _cardHeight,
              gradient: const [
                Color(0xFF3DD6C6),
                Color(0xFF2DB8C9),
                Color(0xFF1E9BBF),
              ],
              cornerGlow: const Color(0xFF7AFFF2),
              onTap: null,
              child: SizedBox(
                height: ringSize,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Today's\nProgress",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                              color: Colors.white,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.track_changes_rounded,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 26,
                          ),
                        ],
                      ),
                    ),
                    _PoseCountRing(
                      size: ringSize,
                      progress: progress,
                      completed: completed,
                      total: total,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _GradientInsightCard(
              height: _cardHeight,
              gradient: const [
                Color(0xFF5B4FB8),
                Color(0xFF3D3589),
                Color(0xFF2A2568),
              ],
              cornerGlow: const Color(0xFF9B8CFF),
              onTap: null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Create\nCustom Routine',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white.withValues(alpha: 0.92),
                        size: 30,
                      ),
                      const Spacer(),
                      _InsightCreateButton(
                        onPressed: onCreateCustomRoutine,
                      ),
                    ],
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

/// Full-width tappable card below [TodayInsightCardsRow] — opens yoga activity history.
class TodayTrackActivityCard extends StatelessWidget {
  const TodayTrackActivityCard({super.key, this.onTap});

  final VoidCallback? onTap;

  static const _cardHeight = 88.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        0,
        YogaPoseGridLayout.horizontalPadding,
        10,
      ),
      child: _GradientInsightCard(
        height: _cardHeight,
        gradient: const [
          Color(0xFF1E6BBF),
          Color(0xFF1A4A8C),
          Color(0xFF152F5E),
        ],
        cornerGlow: const Color(0xFF6BB5FF),
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Track Activity',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'View history, stats & accuracy',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.insights_rounded,
              color: Colors.white.withValues(alpha: 0.92),
              size: 36,
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.75),
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _GradientInsightCard extends StatelessWidget {
  const _GradientInsightCard({
    required this.height,
    required this.gradient,
    required this.cornerGlow,
    required this.child,
    this.onTap,
  });

  final double height;
  final List<Color> gradient;
  final Color cornerGlow;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: gradient.last.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                bottom: -24,
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        cornerGlow.withValues(alpha: 0.45),
                        cornerGlow.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: -16,
                top: -20,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightCreateButton extends StatelessWidget {
  const _InsightCreateButton({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            'Create',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF3D3589),
            ),
          ),
        ),
      ),
    );
  }
}

class _PoseCountRing extends StatelessWidget {
  const _PoseCountRing({
    required this.size,
    required this.progress,
    required this.completed,
    required this.total,
  });

  final double size;
  final double progress;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final stroke = (size * 0.072).clamp(4.5, 7.0);
    final countFont = (size * 0.165).clamp(11.0, 16.0);
    final posesFont = (size * 0.118).clamp(8.0, 11.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress,
              strokeWidth: stroke,
              trackColor: Colors.white.withValues(alpha: 0.28),
              progressColor: Colors.white,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$completed/$total',
                style: GoogleFonts.poppins(
                  fontSize: countFont,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: Colors.white,
                ),
              ),
              Text(
                'poses',
                style: GoogleFonts.poppins(
                  fontSize: posesFont,
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

Future<void> openRoutineSelectionFromTodayPage(
  BuildContext context, {
  required int currentRoutineId,
  required bool embeddedInShell,
  VoidCallback? onSameRoutineRefresh,
}) async {
  if (OrgMembershipPrefs.lockMemberProgram) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Routine and workout days are managed by your organisation.',
        ),
      ),
    );
    return;
  }

  await showHomeRoutineSelectModal(context, allowWhenSelected: true);
  if (!context.mounted) return;

  final after = Globals.sharedPreferences.getInt('selected_routine') ??
      Globals.sharedPreferences.getInt('selectedRoutineId') ??
      Globals.sharedPreferences.getInt('selected_routine_id') ??
      0;

  if (after > 0 && after != currentRoutineId) {
    if (embeddedInShell) {
      if (Get.isRegistered<HomeShellController>()) {
        final shell = Get.find<HomeShellController>();
        shell.openTab(HomeShellController.yogaTabIndex, force: true);
        shell.reloadYogaTab();
      }
    } else if (context.mounted) {
      Navigator.of(context).pop();
    }
    return;
  }
  onSameRoutineRefresh?.call();
}

void openCreateCustomRoutine(BuildContext context) {
  if (OrgMembershipPrefs.lockMemberProgram) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Custom routines are managed by your organisation.'),
      ),
    );
    return;
  }
  Get.to(() => CreateRoutinePage());
}