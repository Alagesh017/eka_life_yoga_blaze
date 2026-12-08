// lib/features/educer_yoga/home/widgets/routine/incomplete_routines_section.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../controller/routine_progress_controller.dart';

class IncompleteRoutinesSection extends StatelessWidget {
  final Function(int routineId) onRoutineTap;

  const IncompleteRoutinesSection({
    super.key,
    required this.onRoutineTap,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RoutineProgressController>();

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: controller.getIncompleteRoutines(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                color: AppColors.primaryColor,
                strokeWidth: 2,
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final incomplete = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.orange.withValues(alpha: 0.15),
                    AppColors.orange.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.orange.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.pending_actions,
                    color: AppColors.orange,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Continue Your Progress',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.orange,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${incomplete.length}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...incomplete.map((routine) => _buildRoutineCard(
                  context,
                  routine,
                  controller,
                )),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  Widget _buildRoutineCard(
    BuildContext context,
    Map<String, dynamic> routine,
    RoutineProgressController controller,
  ) {
    final routineId = routine['routine_id'] ?? 0;
    final routineName = routine['routine_name'] ?? 'Unknown Routine';
    final completedPoses = routine['completed_poses'] ?? 0;
    final totalPoses = routine['total_poses'] ?? 0;
    final percentage = (routine['completion_percentage'] ?? 0.0).toDouble();
    final lastUpdated = routine['last_updated'];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: AppColors.orange.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          // Check for routine switch before navigating
          final canSwitch = await controller.checkAndHandleRoutineSwitch(
            context: context,
            newRoutineId: routineId,
          );

          if (canSwitch) {
            onRoutineTap(routineId);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Progress Circle
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: CircularProgressIndicator(
                      value: percentage / 100,
                      strokeWidth: 5,
                      backgroundColor: AppColors.grey300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getProgressColor(percentage),
                      ),
                    ),
                  ),
                  Text(
                    '${percentage.toInt()}%',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _getProgressColor(percentage),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // Routine Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routineName,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.black90,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.fitness_center,
                          size: 14,
                          color: AppColors.grey600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$completedPoses/$totalPoses poses',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.grey600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: percentage / 100,
                        minHeight: 5,
                        backgroundColor: AppColors.grey300,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getProgressColor(percentage),
                        ),
                      ),
                    ),
                    if (lastUpdated != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Last: ${_formatDate(lastUpdated)}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.grey600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Action Icon
              const Icon(
                Icons.arrow_forward_ios,
                color: AppColors.orange,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getProgressColor(double percentage) {
    if (percentage >= 75) return AppColors.green;
    if (percentage >= 50) return AppColors.primaryColor;
    if (percentage >= 25) return AppColors.orange;
    return AppColors.red;
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        return 'Today';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateStr;
    }
  }
}
