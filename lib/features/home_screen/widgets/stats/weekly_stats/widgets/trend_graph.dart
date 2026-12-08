import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../../styles/themes/app_colors.dart';

class TrendGraph extends StatelessWidget {
  final List<Map<String, dynamic>> fourWeeksData;
  final double maxKcal;

  const TrendGraph({
    super.key,
    required this.fourWeeksData,
    required this.maxKcal,
  });

  Color _getWeekColor(int index) {
    final colors = [
      AppColors.teal500,
      AppColors.purple,
      AppColors.teal600,
      AppColors.darkTeal,
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.teal100,
            AppColors.teal50,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.teal600.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal600.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.teal300,
                      AppColors.teal200,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AppColors.teal600,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress Trend',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black90,
                      ),
                    ),
                    Text(
                      'Calories burned per week',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppColors.black60,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Enhanced Bar Chart
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: fourWeeksData.asMap().entries.map((entry) {
                final index = entry.key;
                final weekData = entry.value;
                final kcal = weekData['kcal'] as double;
                final heightPercentage = maxKcal > 0 ? (kcal / maxKcal) : 0.0;
                final isCurrentWeek = index == 3;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Value badge on top
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color:
                                  _getWeekColor(index).withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            kcal.toStringAsFixed(0),
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _getWeekColor(index),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Bar
                        Container(
                          height: 75 * heightPercentage.clamp(0.15, 1.0),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _getWeekColor(index),
                                _getWeekColor(index).withValues(alpha: 0.75),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(10),
                              bottom: Radius.circular(4),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    _getWeekColor(index).withValues(alpha: 0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            border: isCurrentWeek
                                ? Border.all(
                                    color: _getWeekColor(index),
                                    width: 2,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Week label
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: isCurrentWeek
                                ? _getWeekColor(index)
                                : AppColors.grey100,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'W${index + 1}',
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: isCurrentWeek
                                  ? AppColors.white
                                  : AppColors.black60,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
