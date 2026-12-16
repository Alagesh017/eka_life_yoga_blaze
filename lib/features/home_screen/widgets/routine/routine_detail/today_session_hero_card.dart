import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';
import 'yoga_pose_grid_layout.dart';

/// Recommended session card below yoga hub search (routine name + total hold time).
class TodaySessionHeroCard extends StatelessWidget {
  const TodaySessionHeroCard({
    super.key,
    required this.routineName,
    required this.todayYogas,
    this.onStartSession,
  });

  static const _artAsset = 'assets/routine_back.png';

  final String routineName;
  final List<Map<String, dynamic>> todayYogas;
  final VoidCallback? onStartSession;

  static int totalHoldSeconds(Iterable<Map<String, dynamic>> yogas) {
    var total = 0;
    for (final y in yogas) {
      final sets = (y['sets'] as num?)?.toInt() ?? 3;
      final seconds = (y['seconds'] as num?)?.toInt() ?? 20;
      total += sets * seconds;
    }
    return total;
  }

  static String holdTimeLabel(Iterable<Map<String, dynamic>> yogas) {
    final totalSec = totalHoldSeconds(yogas);
    final poseCount = yogas.length;
    if (totalSec <= 0 && poseCount == 0) return 'No poses scheduled';
    final minutes = (totalSec / 60).ceil().clamp(1, 9999);
    final minLabel = minutes == 1 ? '1 min' : '$minutes min';
    if (poseCount <= 0) return '$minLabel hold';
    final posesLabel = poseCount == 1 ? '1 pose' : '$poseCount poses';
    return '$minLabel hold • $posesLabel';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final accent = HomeScreenTheme.detailPrimary(context);
    final meta = holdTimeLabel(todayYogas);
    final canStart = onStartSession != null && todayYogas.isNotEmpty;

    final gradient = isDark
        ? const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFF141C22),
              Color(0xFF1A2830),
              Color(0xFF1E3340),
            ],
          )
        : const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF4F8FC),
              Color(0xFFE6EEF6),
            ],
          );

    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : accent.withValues(alpha: 0.14);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        10,
        YogaPoseGridLayout.horizontalPadding,
        6,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.35)
                  : accent.withValues(alpha: 0.12),
              blurRadius: isDark ? 12 : 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: canStart ? onStartSession : null,
              child: Ink(
                height: 172,
                decoration: BoxDecoration(
                  gradient: gradient,
                  border: Border.all(color: border, width: 1.1),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: 28,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: isDark ? 0.2 : 0.22),
                                blurRadius: 28,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const SizedBox(width: 88, height: 88),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -6,
                      top: 0,
                      bottom: 0,
                      width: 200,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Image.asset(
                          _artAsset,
                          height: 178,
                          fit: BoxFit.contain,
                          alignment: Alignment.center,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 128, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "TODAY'S SESSION",
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                              color: isDark
                                  ? accent.withValues(alpha: 0.85)
                                  : accent.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            routineName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              height: 1.22,
                              letterSpacing: -0.35,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A2B4A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.07)
                                  : Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.1)
                                    : accent.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 14,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.75)
                                      : AppColors.grey600,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    meta,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: HomeScreenTheme.mutedText(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: canStart ? onStartSession : null,
                            icon: const Icon(Icons.play_arrow_rounded, size: 20),
                            label: Text(
                              'Start Session',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: isDark
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF1A2B4A),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: AppColors.grey300,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              minimumSize: const Size(0, 38),
                              elevation: isDark ? 0 : 2,
                              shadowColor:
                                  const Color(0xFF1A2B4A).withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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