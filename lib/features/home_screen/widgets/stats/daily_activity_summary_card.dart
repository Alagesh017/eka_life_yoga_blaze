import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../../widgets/share/activity_share_helper.dart';

class DailyActivitySummaryCard extends StatelessWidget {
  final String userName;
  final int yogaDone;
  final int yogaTotal;
  final _DailyActivitySummaryController _controller;

  DailyActivitySummaryCard({
    super.key,
    required this.userName,
    this.yogaDone = 0,
    this.yogaTotal = 0,
  }) : _controller = Get.isRegistered<_DailyActivitySummaryController>(
          tag: 'daily-activity-$userName',
        )
            ? Get.find<_DailyActivitySummaryController>(
                tag: 'daily-activity-$userName',
              )
            : Get.put(
                _DailyActivitySummaryController(),
                tag: 'daily-activity-$userName',
                permanent: false,
              );

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [
              AppColors.deepIndigo,
              AppColors.lavenderPurple,
              AppColors.tealCyan,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.tealStart.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCardHeader(),
              const SizedBox(height: 14),
              _buildActivityRows(),
              const SizedBox(height: 14),
              _buildShareButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today\'s Activity',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              _buildDateLabel(),
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        const Spacer(),
        GestureDetector(
          onTap: _controller.loadSteps,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.refresh_rounded,
                color: Colors.white, size: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityRows() {
    final stepProgress = _controller.stepProgress;
    final yogaProgress = yogaTotal > 0 ? (yogaDone / yogaTotal).clamp(0.0, 1.0) : 0.0;
    final calories = _controller.calories;
    final distanceKm = _controller.distanceKm;
    final activeMinutes = _controller.activeMinutes;
    return Column(
      children: [
        _buildProgressRow(
          emoji: '🚶',
          label: 'Steps',
          value: '${_controller.steps.value}',
          subLabel: '/ ${_controller.goal.value}',
          progress: stepProgress,
          progressColor: const Color(0xFF5AD6CE),
        ),
        if (yogaTotal > 0) ...[
          const SizedBox(height: 10),
          _buildProgressRow(
            emoji: '🧘',
            label: 'Yoga',
            value: '$yogaDone/$yogaTotal',
            subLabel: 'exercises',
            progress: yogaProgress,
            progressColor: const Color(0xFFFFD700),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                  icon: Icons.local_fire_department_rounded,
                  value: calories.toStringAsFixed(0),
                  unit: 'kcal'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStat(
                icon: Icons.straighten_rounded,
                value: distanceKm >= 1
                    ? distanceKm.toStringAsFixed(2)
                    : (distanceKm * 1000).toStringAsFixed(0),
                unit: distanceKm >= 1 ? 'km' : 'm',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStat(
                  icon: Icons.timer_rounded,
                  value: activeMinutes.toString(),
                  unit: 'min'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressRow({
    required String emoji,
    required String label,
    required String value,
    required String subLabel,
    required double progress,
    required Color progressColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
            const Spacer(),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  TextSpan(
                    text: '  $subLabel',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildShareButton(BuildContext context) {
    final sharing = _controller.sharing.value;
    return GestureDetector(
      onTap: sharing
          ? null
          : () => _controller.share(
                context: context,
                userName: userName,
                yogaDone: yogaDone,
                yogaTotal: yogaTotal,
              ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: sharing
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.deepTeal),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Preparing share card…',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.deepTeal,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.ios_share_rounded,
                      color: AppColors.deepTeal, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Share My Daily Activity',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepTeal,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _buildDateLabel() {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }
}

class _DailyActivitySummaryController extends GetxController {
  static const _kLastSteps = 'sc_last_known_steps';
  static const _kGoal = 'sc_goal';

  final RxInt steps = 0.obs;
  final RxInt goal = 10000.obs;
  final RxBool sharing = false.obs;

  double get stepProgress =>
      goal.value <= 0 ? 0.0 : (steps.value / goal.value).clamp(0.0, 1.0);
  double get calories => steps.value * 0.04;
  double get distanceKm => steps.value * 0.000762;
  int get activeMinutes => (steps.value / 100).round();

  @override
  void onInit() {
    super.onInit();
    loadSteps();
  }

  Future<void> loadSteps() async {
    final prefs = await SharedPreferences.getInstance();
    steps.value = prefs.getInt(_kLastSteps) ?? 0;
    goal.value = prefs.getInt(_kGoal) ?? 10000;
  }

  Future<void> share({
    required BuildContext context,
    required String userName,
    required int yogaDone,
    required int yogaTotal,
  }) async {
    if (sharing.value) return;
    sharing.value = true;
    try {
      await ActivityShareHelper.shareActivityAsImage(
        context: context,
        userName: userName,
        steps: steps.value,
        stepGoal: goal.value,
        calories: calories,
        distanceKm: distanceKm,
        activeMinutes: activeMinutes,
        yogaDone: yogaDone,
        yogaTotal: yogaTotal,
      );
    } finally {
      sharing.value = false;
    }
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            unit,
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
