import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../styles/themes/app_colors.dart';

class DayDetailsDialog {
  static String _formatHoldTime(int seconds) {
    if (seconds < 60) {
      return '${seconds}s';
    } else if (seconds < 3600) {
      final minutes = seconds ~/ 60;
      final remainingSeconds = seconds % 60;
      return remainingSeconds > 0
          ? '${minutes}m ${remainingSeconds}s'
          : '${minutes}m';
    } else {
      final hours = seconds ~/ 3600;
      final minutes = (seconds % 3600) ~/ 60;
      return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
    }
  }

  static void show(
    DateTime date,
    double kcal,
    int holdTime,
    Color primaryColor, {
    double? yogaKcal,
    double? stepKcal,
    int? steps,
  }) {
    final yoga = yogaKcal ?? kcal;
    final stepCal = stepKcal ?? 0;
    final stepCount = steps ?? 0;
    final dayName = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ][date.weekday - 1];
    final monthName = [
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
    ][date.month - 1];

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.calendar_today,
                      color: primaryColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dayName,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.black90,
                          ),
                        ),
                        Text(
                          '$monthName ${date.day}, ${date.year}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.black60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Get.back(),
                    color: AppColors.black60,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Stats
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.black.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.local_fire_department,
                          color: AppColors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Total Calories',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.black60,
                            ),
                          ),
                        ),
                        Text(
                          '${kcal.toStringAsFixed(1)} kcal',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    if (yoga > 0 || stepCal > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Yoga ${yoga.toStringAsFixed(1)} kcal'
                        '${stepCal > 0 ? ' · Steps ${stepCal.toStringAsFixed(1)} kcal' : ''}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.black60,
                        ),
                      ),
                    ],
                    if (stepCount > 0) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.directions_walk,
                            color: AppColors.teal600,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Steps',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppColors.black60,
                              ),
                            ),
                          ),
                          Text(
                            '$stepCount',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.teal600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Divider(color: AppColors.black.withValues(alpha: 0.1)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.timer,
                          color: AppColors.blue,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Yoga Hold Time',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.black60,
                            ),
                          ),
                        ),
                        Text(
                          _formatHoldTime(holdTime),
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (kcal == 0 && holdTime == 0 && stepCount == 0) ...[
                const SizedBox(height: 16),
                Text(
                  'No activity recorded for this day',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.black60,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static void showMeditationDay(
    DateTime date,
    int durationSeconds,
    Color primaryColor,
  ) {
    final dayName = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ][date.weekday - 1];
    final monthName = [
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
    ][date.month - 1];

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.spa, color: primaryColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dayName,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.black90,
                          ),
                        ),
                        Text(
                          '$monthName ${date.day}, ${date.year}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.black60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Get.back(),
                    color: AppColors.black60,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Meditation',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.black60,
                      ),
                    ),
                  ),
                  Text(
                    _formatHoldTime(durationSeconds),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              if (durationSeconds == 0) ...[
                const SizedBox(height: 12),
                Text(
                  'No meditation recorded for this day',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.black60,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
