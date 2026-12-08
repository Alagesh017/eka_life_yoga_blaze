import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../../app/common/utils/timezone_utils.dart';
import '../helpers/activity_page_theme.dart';
import '../helpers/sequence_activity_helpers.dart';
import 'sequence_activity_cover.dart';
import 'sequence_step_dots.dart';

class ActivityCardTimeline extends StatelessWidget {
  final Map<String, dynamic> activity;
  final VoidCallback? onTap;
  final bool hideDate;

  const ActivityCardTimeline({
    super.key,
    required this.activity,
    this.onTap,
    this.hideDate = false,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = ActivityPageTheme.detailPrimary(context);
    final railColor = primaryColor.withValues(alpha: 0.25);

    const gap3 = SizedBox(width: 3, height: 3);
    const gap4 = SizedBox(width: 4, height: 4);
    const gap6 = SizedBox(width: 6, height: 6);
    const gap8 = SizedBox(width: 8, height: 8);

    // Data
    final DateTime timestamp =
        TimezoneUtils.parseActivityTimestamp(
              Map<String, dynamic>.from(activity),
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0);

    String formatNumber(dynamic n) {
      if (n == null) return '0';
      if (n is num) return n.toStringAsFixed(n is int ? 0 : 1);
      return n.toString();
    }

    final calories = activity["calories"];
    final totalTime = activity["totalTime"];
    final holdTime = activity["holdTime"];
    final yogaName = (activity["yogaName"] ?? "Unknown Yoga").toString();

    final accuracy = (activity["accuracy"] is num)
        ? (activity["accuracy"] as num).toDouble().clamp(0, 100)
        : 0.0;

    final isSequence = SequenceActivityHelpers.isSequenceSession(activity);
    final completedSteps =
        SequenceActivityHelpers.completedStepCount(activity);
    final totalSteps = SequenceActivityHelpers.totalSteps(activity);

    const kcalColor = AppColors.deepOrange;
    const timeColor = AppColors.indigo;
    const holdColor = AppColors.purple;

    Widget header() {
      return Row(
        children: [
          if (isSequence) ...[
            SequenceActivityCover(activity: activity, size: 40),
            gap4,
          ] else ...[
            Icon(Icons.self_improvement_rounded,
                color: primaryColor, size: 14),
            gap4,
          ],
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: primaryColor.withValues(alpha: 0.28)),
                borderRadius: BorderRadius.circular(10),
                color: ActivityPageTheme.accentSurface(context),
              ),
              child: Text(
                yogaName,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: ActivityPageTheme.headingText(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      );
    }

    // Stats (smaller)
    Widget stats() {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          _StatChip(
            icon: Icons.local_fire_department_rounded,
            label: 'Calories',
            value: "${formatNumber(calories)} kcal",
            color: kcalColor,
          ),
          if (isSequence) ...[
            _StatChip(
              icon: Icons.linear_scale_rounded,
              label: 'Steps',
              value: '$completedSteps/$totalSteps',
              color: AppColors.teal600,
            ),
            _StatChip(
              icon: Icons.percent_rounded,
              label: 'Score',
              value: '${accuracy.toStringAsFixed(0)}%',
              color: holdColor,
            ),
          ] else ...[
            _StatChip(
              icon: Icons.hourglass_bottom_rounded,
              label: 'Duration',
              value: "${formatNumber(totalTime)} s",
              color: timeColor,
            ),
            _StatChip(
              icon: Icons.timer_rounded,
              label: 'Hold',
              value: "${formatNumber(holdTime)} s",
              color: holdColor,
            ),
          ],
        ],
      );
    }

    // Accuracy row (smaller)
    Widget accuracyRow() {
      return Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(
              children: [
                Icon(Icons.task_alt_rounded,
                    size: 12, color: primaryColor),
                gap3,
                Text(
                  "Accuracy",
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: ActivityPageTheme.mutedText(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          gap6,
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: accuracy / 100.0,
                minHeight: 6.5,
                backgroundColor: primaryColor.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(
                  accuracy >= 80
                      ? AppColors.green
                      : accuracy >= 50
                          ? AppColors.orange
                          : AppColors.red,
                ),
              ),
            ),
          ),
          gap4,
          Text(
            "${accuracy.toStringAsFixed(0)}%",
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w800,
              fontSize: 10.5,
              color: ActivityPageTheme.bodyText(context),
            ),
          ),
        ],
      );
    }

    // Footer (smaller)
    Widget footer() {
      return Row(
        children: [
          Icon(Icons.calendar_month_rounded,
              size: 12.5, color: ActivityPageTheme.subtleText(context)),
          gap3,
          Text(
            DateFormat('EEE, MMM d').format(timestamp),
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: ActivityPageTheme.mutedText(context),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    // Left time column (smaller)
    Widget timeColumn() {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              DateFormat('hh:mm a').format(timestamp),
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: ActivityPageTheme.bodyText(context),
              ),
            ),
          ),
          gap6,
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: ActivityPageTheme.cardSurface(context),
              shape: BoxShape.circle,
              border: Border.all(color: primaryColor, width: 2),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.35),
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                )
              ],
            ),
          ),
          gap6,
          ConstrainedBox(
            constraints: const BoxConstraints.tightFor(width: 2, height: 46),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: railColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      );
    }

    // Card shell (tighter paddings)
    Widget cardShell() {
      return Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: ActivityPageTheme.cardGradient(context),
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: ActivityPageTheme.cardShadow(context),
                  blurRadius: 8,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ActivityPageTheme.border(context),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header(),
                    gap8,
                    stats(),
                    gap8,
                    if (!isSequence) accuracyRow(),
                    if (isSequence && totalSteps > 0) ...[
                      gap8,
                      SequenceStepDots(activity: activity, ringSize: 38),
                    ],
                    if (!hideDate) ...[gap8, footer()],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label:
          'Yoga session, $yogaName, ${DateFormat('hh:mm a').format(timestamp)}',
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints.tightFor(width: 3, height: 84),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: railColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            gap6,
            SizedBox(width: 68, child: timeColumn()),
            gap8,
            Expanded(child: cardShell()),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = GoogleFonts.poppins(
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      color: ActivityPageTheme.bodyText(context),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              value,
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
