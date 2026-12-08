import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../styles/themes/app_colors.dart';

class RoutineCard extends StatelessWidget {
  final String routineName;
  final String? difficultyLevel;
  final int? completedToday;
  final int? totalToday;
  final VoidCallback onTap;

  const RoutineCard({
    super.key,
    required this.routineName,
    this.difficultyLevel,
    this.completedToday,
    this.totalToday,
    required this.onTap,
  });

  Color _getLevelColor() {
    final level = difficultyLevel?.toLowerCase() ?? '';
    if (level.contains('beginner')) return AppColors.green600;
    if (level.contains('intermediate')) return AppColors.orange;
    if (level.contains('advanced')) return AppColors.red;
    return AppColors.primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    final hasProgress =
        completedToday != null && totalToday != null && totalToday! > 0;
    final progressPercent = hasProgress ? (completedToday! / totalToday!) : 0.0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shadowColor: AppColors.black.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      routineName,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black90,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColors.grey600,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (difficultyLevel != null &&
                      difficultyLevel!.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getLevelColor().withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getLevelColor().withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.flag_rounded,
                            size: 12,
                            color: _getLevelColor(),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            difficultyLevel![0].toUpperCase() +
                                difficultyLevel!.substring(1),
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _getLevelColor(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  if (hasProgress) ...[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 14,
                                color: completedToday! > 0
                                    ? AppColors.green600
                                    : AppColors.grey400,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$completedToday of $totalToday completed',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: AppColors.grey600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progressPercent,
                              backgroundColor: AppColors.grey300,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                completedToday! > 0
                                    ? AppColors.green600
                                    : AppColors.grey400,
                              ),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Not started today',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.grey600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
