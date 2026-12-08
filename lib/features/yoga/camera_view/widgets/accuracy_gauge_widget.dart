import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import '../../../../styles/themes/app_colors.dart';

class AccuracyGaugeWidget extends StatelessWidget {
  final double displayedAccuracy;
  final bool showSkip;
  final VoidCallback? onSkip;
  final String skipLabel;

  const AccuracyGaugeWidget({
    super.key,
    required this.displayedAccuracy,
    this.showSkip = false,
    this.onSkip,
    this.skipLabel = 'Skip pose',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryColor.withValues(alpha: 0.4),
            AppColors.black90.withValues(alpha: 0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events_rounded,
                color: AppColors.white.withValues(alpha: 0.8),
                size: 14,
              ),
              const SizedBox(width: 5),
              const Text(
                'Accuracy',
                style: TextStyle(
                  color: AppColors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 70,
            width: 70,
            child: SfRadialGauge(
              animationDuration: 200,
              axes: <RadialAxis>[
                RadialAxis(
                  minimum: 0,
                  maximum: 100,
                  showLabels: false,
                  showTicks: false,
                  axisLineStyle: const AxisLineStyle(
                    thickness: 0.14,
                    thicknessUnit: GaugeSizeUnit.factor,
                  ),
                  pointers: <GaugePointer>[
                    NeedlePointer(
                      value: displayedAccuracy,
                      needleColor: AppColors.white,
                      knobStyle: const KnobStyle(
                        color: AppColors.primaryColor,
                        borderColor: AppColors.white,
                        borderWidth: 0.02,
                      ),
                      enableAnimation: true,
                      animationDuration: 200,
                      needleLength: 0.6,
                      needleStartWidth: 1,
                      needleEndWidth: 3,
                    )
                  ],
                  ranges: <GaugeRange>[
                    GaugeRange(
                      startValue: 0,
                      endValue: 60,
                      color: AppColors.red,
                      startWidth: 0.14,
                      endWidth: 0.14,
                      sizeUnit: GaugeSizeUnit.factor,
                    ),
                    GaugeRange(
                      startValue: 60,
                      endValue: 80,
                      color: AppColors.orange,
                      startWidth: 0.14,
                      endWidth: 0.14,
                      sizeUnit: GaugeSizeUnit.factor,
                    ),
                    GaugeRange(
                      startValue: 80,
                      endValue: 100,
                      color: AppColors.green,
                      startWidth: 0.14,
                      endWidth: 0.14,
                      sizeUnit: GaugeSizeUnit.factor,
                    ),
                  ],
                  annotations: <GaugeAnnotation>[
                    GaugeAnnotation(
                      widget: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${displayedAccuracy.round()}%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      angle: 90,
                      positionFactor: 0.6,
                    )
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
        ),
        if (showSkip && onSkip != null) ...[
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onSkip,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.white,
              backgroundColor: AppColors.black.withValues(alpha: 0.45),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: AppColors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
            icon: const Icon(Icons.skip_next_rounded, size: 20),
            label: Text(
              skipLabel,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
