// ignore_for_file: library_private_types_in_public_api, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../widgets/custom_appbar.dart';
import '../../home_screen/model/meditation_model.dart';
import '../../home_screen/view/helpers/meditation_duration_format.dart';
import '../controller/meditation_tracking_controller.dart';

class MeditationTrackingScreen extends StatelessWidget {
  MeditationTrackingScreen({super.key}) {
    // The controller is reused by GetX when the route is opened again.
    // Refresh here so View Progress reflects sessions saved after the
    // previous visit.
    c.loadData();
  }

  final MeditationTrackingController c =
      Get.isRegistered<MeditationTrackingController>(
              tag: 'meditation-tracking')
          ? Get.find<MeditationTrackingController>(tag: 'meditation-tracking')
          : Get.put(
              MeditationTrackingController(),
              tag: 'meditation-tracking',
              permanent: false,
            );

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        backgroundColor: HomeScreenTheme.pageBackground(context),
        appBar: const CustomAppBar(
          title: 'Meditation Tracking',
          showBackButton: true,
          showMenu: false,
          showHomeButton: false,
        ),
        body: FeatureSafeBody(
          child: c.isLoading.value
              ? _buildLoadingState()
              : _buildContent(context),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.tealStart),
    );
  }

  Widget _buildContent(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => c.loadData(context),
      color: AppColors.tealStart,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(() => _buildDatePickerRow(context)),
            const SizedBox(height: 16),
            if (!_hasActivityForSelectedDay())
              _buildEmptyState(context)
            else ...[
              _buildSummaryCards(context),
              const SizedBox(height: 24),
              _buildSelectedDaySessions(context),
            ],
          ],
        ),
      ),
    );
  }

  bool _hasActivityForSelectedDay() {
    final day = c.selectedDayData.value;
    if (day == null) return false;
    return day.totalDurationSeconds > 0 || day.sessions.isNotEmpty;
  }

  Widget _buildDatePickerRow(BuildContext context) {
    final selected = c.selectedDay.value;
    final isToday = c.isSelectedToday;
    final subtitle = isToday
        ? 'Showing today\'s meditation'
        : _getDayName(selected);
    final isDark = HomeScreenTheme.isDark(context);
    final accent =
        isDark ? AppColors.teal400 : AppColors.tealStart;
    final titleColor = HomeScreenTheme.headingText(context);
    final subtitleColor = HomeScreenTheme.secondaryText(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HomeScreenTheme.border(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isToday ? 'Today' : _formatDate(selected),
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          if (!isToday)
            TextButton(
              onPressed: () => c.setToToday(context),
              style: TextButton.styleFrom(
                foregroundColor: accent,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                'Today',
                style: GoogleFonts.poppins(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          TextButton.icon(
            onPressed: () => c.pickDate(context),
            icon: Icon(Icons.calendar_month_rounded,
                color: accent, size: 20),
            label: Text(
              'Pick date',
              style: GoogleFonts.poppins(
                color: accent,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: accent,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              backgroundColor: isDark
                  ? HomeScreenTheme.elevatedSurface(context)
                  : HomeScreenTheme.accentSurface(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isDark
                    ? BorderSide(color: accent.withValues(alpha: 0.35))
                    : BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.tealStart.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.self_improvement_rounded,
                size: 60,
                color: AppColors.tealStart,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              c.isSelectedToday
                  ? 'No meditation today yet'
                  : 'No meditation on this day',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: HomeScreenTheme.bodyText(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Complete a session to see it here, or pick another date',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: HomeScreenTheme.mutedText(context),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: HomeScreenTheme.brandGradient(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.tealStart.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.isSelectedToday ? "Today's Practice" : 'Day Total',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDuration(
                        c.summaryStats['totalDurationSeconds'] as int? ?? 0),
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.self_improvement_rounded,
                  color: AppColors.white,
                  size: 32,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildStatColumn(
                  'Total Sessions',
                  c.summaryStats['totalSessions']?.toString() ?? '0',
                  Icons.calendar_month_rounded,
                ),
              ),
              Container(
                  width: 1,
                  height: 40,
                  color: AppColors.white.withValues(alpha: 0.3)),
              Expanded(
                child: _buildStatColumn(
                  'Avg / session',
                  c.summaryStats['averageDurationLabel'] as String? ?? '—',
                  Icons.timelapse_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: AppColors.white70),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.poppins(fontSize: 12, color: AppColors.white70),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDaySessions(BuildContext context) {
    final day = c.selectedDayData.value;
    if (day == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Session details',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: HomeScreenTheme.bodyText(context),
          ),
        ),
        const SizedBox(height: 16),
        _buildDateCard(context, day),
      ],
    );
  }

  // Helper methods
  String _formatDuration(int seconds) =>
      MeditationDurationFormat.display(seconds);

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatClock(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _getDayName(DateTime date) {
    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[date.weekday - 1];
  }

  Widget _buildDateCard(BuildContext context, MeditationDayData dayData) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: HomeScreenTheme.isDark(context)
              ? HomeScreenTheme.border(context)
              : AppColors.teal50,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: HomeScreenTheme.cardShadow(context),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.teal100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.event_note_rounded,
                        size: 20, color: AppColors.tealStart),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getDayName(DateTime.parse(dayData.date)),
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: HomeScreenTheme.bodyText(context),
                        ),
                      ),
                      Text(
                        _formatDate(DateTime.parse(dayData.date)),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: HomeScreenTheme.mutedText(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatDuration(dayData.totalDurationSeconds),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.tealStart,
                    ),
                  ),
                  Text(
                    '${dayData.totalSessions} sessions',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: HomeScreenTheme.mutedText(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...dayData.sessions.map(
            (session) => _buildSessionTile(context, session),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionTile(BuildContext context, MeditationSession session) {
    final typeLabel = session.meditationType.isNotEmpty
        ? session.meditationType
        : 'Breathing';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HomeScreenTheme.accentSurface(context).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HomeScreenTheme.isDark(context)
              ? HomeScreenTheme.border(context)
              : AppColors.teal100,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: HomeScreenTheme.brandGradient(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.self_improvement_rounded,
                color: AppColors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.meditationTitle.isNotEmpty
                      ? session.meditationTitle
                      : 'Meditation',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: HomeScreenTheme.bodyText(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  typeLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.tealStart,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatClock(session.startTime)} – ${_formatClock(session.endTime)} · ${session.completedCycles} cycles',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: HomeScreenTheme.mutedText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatDuration(session.durationSeconds),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.tealStart,
                ),
              ),
              Text(
                'duration',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
