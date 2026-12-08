import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga/camera_view/widgets/accuracy_gauge_widget.dart';
import '../../yoga/camera_view/widgets/low_accuracy_coach_overlay.dart';
import '../../yoga/camera_view/widgets/switch_camera_button.dart';
import '../../yoga/camera_view/widgets/yoga_eval_status_dot.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import '../session/yoga_blaze_session_ui_controller.dart';
import 'yoga_balloon_pop_widget.dart';
import 'yoga_hold_timer_widget.dart';
import 'yoga_pose_reference_image.dart';

class YogaBlazePracticeOverlay extends StatelessWidget {
  const YogaBlazePracticeOverlay({
    super.key,
    required this.session,
    required this.requiredSeconds,
    required this.onBack,
    required this.onToggleCamera,
    required this.cameraLoading,
    required this.cameraSwitching,
    required this.onBalloonPop,
    required this.onSkipPose,
  });

  final YogaBlazeSessionUiController session;
  final int requiredSeconds;
  final VoidCallback onBack;
  final VoidCallback onToggleCamera;
  final bool cameraLoading;
  final bool cameraSwitching;
  final VoidCallback onBalloonPop;
  final VoidCallback onSkipPose;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top + 8;
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: session.coachVisible,
          builder: (context, visible, _) {
            if (!visible) return const SizedBox.shrink();
            return Positioned.fill(
              child: IgnorePointer(
                child: LowAccuracyCoachOverlay(
                  poseImage: YogaPoseReferenceImage(
                    imageUrl: session.imageUrl,
                    fullScreen: true,
                  ),
                ),
              ),
            );
          },
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            return Positioned(
              top: topPad,
              left: 12,
              right: 12,
              child: _StatusHeader(
                session: session,
                onBack: onBack,
              ),
            );
          },
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            return Positioned(
              bottom: 280,
              right: 16,
              child: YogaHoldTimerWidget(
                key: ValueKey('hold-${session.currentSet}'),
                requiredSeconds: requiredSeconds,
              ),
            );
          },
        ),
        Positioned(
          bottom: 90,
          left: 0,
          right: 0,
          child: Center(
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) {
                final showSkip = session.hasNextYogaInRoutine &&
                    !session.showBalloon &&
                    !session.showNextYogaButton;
                return ValueListenableBuilder<double>(
                  valueListenable: session.displayedAccuracy,
                  builder: (context, accuracy, __) {
                    return AccuracyGaugeWidget(
                      displayedAccuracy: accuracy,
                      showSkip: showSkip,
                      onSkip: onSkipPose,
                    );
                  },
                );
              },
            ),
          ),
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            if (!session.showBalloon) return const SizedBox.shrink();
            return Positioned(
              top: topPad + 212,
              right: 12,
              child: YogaBalloonPopWidget(onPop: onBalloonPop),
            );
          },
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            if (!session.showNextYogaButton) return const SizedBox.shrink();
            return Positioned(
              bottom: 90,
              left: 0,
              right: 0,
              child: Center(
                child: ElevatedButton.icon(
                  onPressed: onBalloonPop,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 24),
                  label: const Text(
                    'Next Yoga',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        SwitchCameraButton(
          isSwitching: cameraSwitching,
          isDisabled: cameraLoading,
          onPressed: onToggleCamera,
        ),
        const Positioned(
          bottom: 24,
          left: 16,
          child: YogaEvalStatusDot(alignment: Alignment.bottomLeft),
        ),
      ],
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({
    required this.session,
    required this.onBack,
  });

  final YogaBlazeSessionUiController session;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final subLabel = YogaSequenceRuntime.isActiveSession
        ? YogaSequenceRuntime.config
            .stepTitle(Calculation.currentPoseIndex)
        : 'Set ${session.currentSet}';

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
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 92, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onBack,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.title,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subLabel,
                          style: TextStyle(
                            color: AppColors.white.withValues(alpha: 0.85),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<double>(
                valueListenable: session.displayedAccuracy,
                builder: (context, accuracy, _) {
                  return ValueListenableBuilder<String>(
                    valueListenable: session.feedbackLabel,
                    builder: (context, res, __) {
                      return Text(
                        res.isNotEmpty ? res : 'Align with the reference pose',
                        style: TextStyle(
                          color: accuracy >= 65
                              ? AppColors.green
                              : AppColors.white.withValues(alpha: 0.9),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 78,
            height: 88,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: AppColors.white,
                child: YogaPoseReferenceImage(imageUrl: session.imageUrl),
              ),
            ),
          ),
        ),
      ],
    );
  }
}