import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../../styles/themes/app_colors.dart';

class SummaryCards extends StatelessWidget {
  final double totalKcal;
  final int totalHoldTime;
  final String Function(int) formatHoldTime;

  const SummaryCards({
    super.key,
    required this.totalKcal,
    required this.totalHoldTime,
    required this.formatHoldTime,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildPremiumSummaryCard(
            icon: Icons.local_fire_department_rounded,
            iconColor: AppColors.indigo,
            gradientColors: const [AppColors.blue50, AppColors.grey100],
            label: 'Total Calories',
            value: totalKcal.toStringAsFixed(0),
            unit: 'kcal',
            subtitle: 'Last 4 weeks combined',
            progress: 0.75,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _buildPremiumSummaryCard(
            icon: Icons.timer_outlined,
            iconColor: AppColors.purple,
            gradientColors: const [AppColors.lavendar, AppColors.grey100],
            label: 'Total Yoga Hold Time',
            value: formatHoldTime(totalHoldTime),
            unit: '',
            subtitle: 'Last 4 weeks combined',
            progress: 0.65,
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumSummaryCard({
    required IconData icon,
    required Color iconColor,
    required List<Color> gradientColors,
    required String label,
    required String value,
    required String unit,
    required String subtitle,
    required double progress,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: iconColor.withValues(alpha: 0.4),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: iconColor.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: iconColor.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: 34),
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.black60,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black90,
                    height: 1.0,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.black60,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: AppColors.black60.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
