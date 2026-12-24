import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga/camera_view/widgets/low_accuracy_coach_overlay.dart';
import '../../yoga/camera_view/widgets/review_button_widget.dart';
import '../../yoga/camera_view/widgets/switch_camera_button.dart';
import '../../yoga/camera_view/widgets/yoga_eval_status_dot.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';
import 'yoga_balloon_pop_widget.dart';
import '../../yoga/camera_view/widgets/accuracy_gauge_widget.dart';
import 'yoga_blaze_sequence_hold_ring.dart';
import 'yoga_blaze_status_panel.dart';
import 'yoga_connectivity_indicator.dart';
import 'yoga_hold_timer_widget.dart';

/// Legacy [CameraView] overlay layout — lightweight widgets (no Syncfusion on gauge).
class YogaBlazeLiteHud extends StatelessWidget {
  const YogaBlazeLiteHud({
    super.key,
    required this.title,
    required this.balloonKey,
    required this.imageUrl,
    required this.accuracy,
    required this.currentSet,
    required this.totalSets,
    required this.requiredSeconds,
    required this.showCoachImage,
    required this.showBalloon,
    required this.showNextYoga,
    required this.showSkip,
    required this.showSwitchSet,
    required this.cameraLoading,
    required this.cameraSwitching,
    required this.onBack,
    required this.onToggleCamera,
    required this.onAdvance,
    required this.onSkipPose,
    required this.onReview,
    this.onCoachOverlayFinished,
  });

  final String title;
  final GlobalKey balloonKey;
  final String imageUrl;
  final int accuracy;
  final int currentSet;
  final int totalSets;
  final int requiredSeconds;
  final bool showCoachImage;
  final bool showBalloon;
  final bool showNextYoga;
  final bool showSkip;
  final bool showSwitchSet;
  final bool cameraLoading;
  final bool cameraSwitching;
  final VoidCallback onBack;
  final VoidCallback onToggleCamera;
  final VoidCallback onAdvance;
  final VoidCallback onSkipPose;
  final VoidCallback onReview;
  final VoidCallback? onCoachOverlayFinished;

  @override
  Widget build(BuildContext context) {
    final isSeq = YogaSequenceRuntime.isActiveSession;
    final skipLabel = isSeq ? 'Skip step' : 'Skip pose';

    return DefaultTextStyle.merge(
      style: const TextStyle(decoration: TextDecoration.none),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showCoachImage)
            Positioned.fill(
              child: LowAccuracyCoachOverlay(
                onFinished: onCoachOverlayFinished,
              ),
            ),
          Positioned(
            top: 70,
            left: 12,
            right: 12,
            child: YogaBlazeStatusPanel(
              title: title,
              imageUrl: imageUrl,
              currentSet: currentSet,
              accuracy: accuracy,
              onBack: onBack,
            ),
          ),
          ReviewButtonWidget(onPressed: onReview),
          Positioned(
            bottom: 280,
            right: 16,
            child: isSeq
                ? YogaBlazeSequenceHoldRing(
                    accuracy: accuracy.toDouble(),
                  )
                : YogaHoldTimerWidget(
                    key: ValueKey('hold-$currentSet'),
                    requiredSeconds: requiredSeconds,
                  ),
          ),
          Positioned(
            bottom: 90,
            left: 0,
            right: 0,
            child: Center(
              child: AccuracyGaugeWidget(
                displayedAccuracy: accuracy.clamp(0, 100).toDouble(),
                showSkip: showSkip && !showBalloon && !showNextYoga,
                onSkip: onSkipPose,
                skipLabel: skipLabel,
              ),
            ),
          ),
          if (showSwitchSet && currentSet < totalSets && !isSeq)
            Positioned(
              right: 16,
              bottom: 240,
              child: GestureDetector(
                onTap: onAdvance,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.green.withValues(alpha: 0.9),
                        AppColors.green,
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.black.withValues(alpha: 0.4),
                        blurRadius: 12,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.white,
                    size: 32,
                  ),
                ),
              ),
            ),
          if (showBalloon)
            Positioned(
              top: 260,
              right: 12,
              child: SizedBox(
                key: balloonKey,
                child: YogaBalloonPopWidget(onPop: onAdvance),
              ),
            ),
          if (showNextYoga)
            Positioned(
              bottom: 90,
              left: 0,
              right: 0,
              child: Center(
                child: ElevatedButton.icon(
                  onPressed: onAdvance,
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
                    elevation: 8,
                    shadowColor: AppColors.black.withValues(alpha: 0.4),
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
          const YogaConnectivityIndicator(),
        ],
      ),
    );
  }
}
