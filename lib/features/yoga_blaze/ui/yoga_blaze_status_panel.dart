import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import 'yoga_blaze_eval_message.dart';
import 'yoga_pose_reference_image.dart';

/// Top status card — aligned with legacy [CameraView._buildStatusWidget].
class YogaBlazeStatusPanel extends StatelessWidget {
  const YogaBlazeStatusPanel({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.currentSet,
    required this.accuracy,
    required this.onBack,
  });

  final String title;
  final String imageUrl;
  final int currentSet;
  final int accuracy;
  final VoidCallback onBack;

  static const _plainText = TextStyle(
    color: AppColors.white,
    fontWeight: FontWeight.bold,
    fontSize: 15,
    letterSpacing: 0.3,
    decoration: TextDecoration.none,
    decorationColor: Colors.transparent,
  );

  @override
  Widget build(BuildContext context) {
    final subLabel = YogaSequenceRuntime.isActiveSession
        ? YogaSequenceRuntime.config
            .stepTitle(Calculation.currentPoseIndex)
        : 'Set $currentSet';

    final message = YogaBlazeEvalMessage.primary();
    final iconColor = _feedbackColor(accuracy);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.teal700.withValues(alpha: 0.85),
                AppColors.teal900.withValues(alpha: 0.9),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.3),
                blurRadius: 12,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding:
              const EdgeInsets.fromLTRB(20, 16, 96, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onBack,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.white.withValues(alpha: 0.3),
                            AppColors.white.withValues(alpha: 0.25),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.5),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.white,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            letterSpacing: 0.3,
                            decoration: TextDecoration.none,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            subLabel,
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.none,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.white.withValues(alpha: 0.0),
                      AppColors.white.withValues(alpha: 0.3),
                      AppColors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (message.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _feedbackIcon(accuracy),
                        color: iconColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _plainText,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 85,
            height: 95,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.2),
                  blurRadius: 6,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ColoredBox(
                color: AppColors.white,
                child: YogaPoseReferenceImage(imageUrl: imageUrl),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static Color _feedbackColor(int accuracy) {
    if (accuracy >= 65) return AppColors.green;
    if (accuracy >= 45) return AppColors.orange;
    return AppColors.red;
  }

  static IconData _feedbackIcon(int accuracy) {
    if (Calculation.annotationType == 'false') {
      return Icons.warning_amber_rounded;
    }
    if (accuracy >= 65) return Icons.favorite;
    if (accuracy >= 45) return Icons.self_improvement;
    return Icons.sentiment_dissatisfied;
  }
}