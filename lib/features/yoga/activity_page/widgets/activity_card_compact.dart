// ignore_for_file: unused_local_variable, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../styles/themes/app_colors.dart';
import '../helpers/activity_page_theme.dart';
import '../helpers/sequence_activity_helpers.dart';
import 'sequence_activity_cover.dart';
import 'sequence_step_dots.dart';

class ActivityCardCompact extends StatelessWidget {
  final Map<String, dynamic> activity;
  final VoidCallback? onTap;

  final EdgeInsets outerMargin;

  const ActivityCardCompact({
    super.key,
    required this.activity,
    this.onTap,
    this.outerMargin = const EdgeInsets.only(bottom: 10),
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = ActivityPageTheme.detailPrimary(context);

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

    const h8 = SizedBox(height: 8);
    const h9 = SizedBox(height: 9);
    const w6 = SizedBox(width: 6);
    const w7 = SizedBox(width: 7);

    final titleStyle = GoogleFonts.poppins(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: ActivityPageTheme.headingText(context),
    );
    final subStyle = GoogleFonts.poppins(
      fontSize: 10,
      color: ActivityPageTheme.mutedText(context),
      fontWeight: FontWeight.w500,
    );
    final timeStyle = GoogleFonts.poppins(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: ActivityPageTheme.bodyText(context),
    );
    final statStyle = GoogleFonts.poppins(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: ActivityPageTheme.bodyText(context),
    );
    final percentStyle = GoogleFonts.poppins(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: ActivityPageTheme.bodyText(context),
    );

    return Semantics(
      container: true,
      label:
          'Yoga session, $yogaName, ${DateFormat('hh:mm a').format(timestamp)}',
      child: Container(
        margin: outerMargin,
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Ink(
              decoration: BoxDecoration(
                color: ActivityPageTheme.cardSurface(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ActivityPageTheme.border(context)),
                boxShadow: [
                  BoxShadow(
                    color: ActivityPageTheme.cardShadow(context),
                    blurRadius: 9,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isSequence) ...[
                          SequenceActivityCover(activity: activity),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            yogaName,
                            style: titleStyle,
                            maxLines: isSequence ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        w7,
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            DateFormat('hh:mm a').format(timestamp),
                            style: timeStyle,
                          ),
                        ),
                      ],
                    ),
                    h9,
                    Center(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _CompactPill(
                            icon: Icons.local_fire_department_rounded,
                            text: "${formatNumber(calories)} kcal",
                            color: AppColors.deepOrange,
                            textStyle: statStyle,
                            iconSize: 16,
                            padH: 10,
                            padV: 6,
                          ),
                          if (isSequence) ...[
                            _CompactPill(
                              icon: Icons.linear_scale_rounded,
                              text: '$completedSteps/$totalSteps steps',
                              color: AppColors.teal600,
                              textStyle: statStyle,
                              iconSize: 16,
                              padH: 10,
                              padV: 6,
                            ),
                            _CompactPill(
                              icon: Icons.percent_rounded,
                              text: '${accuracy.toStringAsFixed(0)}%',
                              color: AppColors.purple,
                              textStyle: statStyle,
                              iconSize: 16,
                              padH: 10,
                              padV: 6,
                            ),
                          ] else ...[
                            _CompactPill(
                              icon: Icons.hourglass_bottom_rounded,
                              text: "${formatNumber(totalTime)} s",
                              color: AppColors.indigo,
                              textStyle: statStyle,
                              iconSize: 16,
                              padH: 10,
                              padV: 6,
                            ),
                            _CompactPill(
                              icon: Icons.timer_rounded,
                              text: "${formatNumber(holdTime)} s",
                              color: AppColors.purple,
                              textStyle: statStyle,
                              iconSize: 16,
                              padH: 10,
                              padV: 6,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!isSequence) ...[
                      h9,
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: accuracy / 100.0,
                                minHeight: 7,
                                backgroundColor:
                                    primaryColor.withValues(alpha: 0.12),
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
                          w7,
                          Text("${accuracy.toStringAsFixed(0)}%",
                              style: percentStyle),
                        ],
                      ),
                    ],
                    if (isSequence && totalSteps > 0) ...[
                      h9,
                      SequenceStepDots(activity: activity, ringSize: 44),
                    ],
                    h8,
                    Row(
                      children: [
                        Icon(Icons.calendar_month_rounded,
                            size: 14,
                            color: ActivityPageTheme.mutedText(context)),
                        const SizedBox(width: 5),
                        Text(
                          DateFormat('EEE, MMM d').format(timestamp),
                          style: subStyle,
                        ),
                        const Spacer(),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final TextStyle textStyle;
  final double iconSize;
  final double padH;
  final double padV;

  const _CompactPill({
    required this.icon,
    required this.text,
    required this.color,
    required this.textStyle,
    this.iconSize = 16,
    this.padH = 10,
    this.padV = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: color),
          const SizedBox(width: 6),
          Text(text, style: textStyle),
        ],
      ),
    );
  }
}
