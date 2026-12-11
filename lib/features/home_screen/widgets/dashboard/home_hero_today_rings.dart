import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controller/home_controller.dart';
import '../../view/helpers/home_today_progress_snapshot.dart';
import '../../view/helpers/meditation_duration_format.dart';
import '../stats/activity_progress_rings.dart';

class _HeroBarMetric {
  const _HeroBarMetric({
    required this.label,
    required this.current,
    required this.goal,
    required this.progress,
  });

  final String label;
  final String current;
  final String goal;
  final double progress;
}

/// Glass-backed mini bar chart for today's metrics (hero right side).
class HomeHeroTodayBars extends StatelessWidget {
  const HomeHeroTodayBars({super.key, required this.chartHeight});

  final double chartHeight;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!Get.isRegistered<HomeController>()) {
        return _glassBox(context, _metricsFromSnapshot(HomeTodayProgressSnapshot.empty));
      }

      final controller = Get.find<HomeController>();
      HomeTodayProgressSnapshot.watchReactiveValues(controller);
      final snap = HomeTodayProgressSnapshot.fromController(controller);
      return _glassBox(context, _metricsFromSnapshot(snap));
    });
  }

  static List<_HeroBarMetric> _metricsFromSnapshot(HomeTodayProgressSnapshot snap) {
    final medCurrent = MeditationDurationFormat.display(snap.meditationSec);
    return [
      _HeroBarMetric(
        label: 'Calories',
        current: '${snap.totalBurnKcal}',
        goal: '${snap.calorieGoal}',
        progress: snap.calProgress,
      ),
      _HeroBarMetric(
        label: 'Meditation',
        current: medCurrent,
        goal: '${snap.meditationGoalMin}m',
        progress: snap.medProgress,
      ),
      _HeroBarMetric(
        label: 'Steps',
        current: _compactSteps(snap.steps),
        goal: _compactSteps(snap.stepGoal),
        progress: snap.stepsProgress,
      ),
    ];
  }

  static String _compactSteps(int n) {
    if (n >= 10000) return '${(n / 1000).toStringAsFixed(1)}k';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }

  Widget _glassBox(BuildContext context, List<_HeroBarMetric> metrics) {
    const onHero = true;
    final colors = ActivityProgressRingPalette.ringColors(
      context,
      onDarkOverlay: onHero,
    );
    final boxHeight =
        chartHeight.isFinite && chartHeight > 0 ? chartHeight : 88.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          height: boxHeight,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withValues(alpha: 0.14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(3, (i) {
              final m = metrics[i];
              final p = m.progress.clamp(0.0, 1.0);
              final color = colors[i];
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, barConstraints) {
                            final trackH = barConstraints.maxHeight;
                            final fillH = trackH <= 0
                                ? 0.0
                                : (trackH * p).clamp(
                                    p > 0 ? 4.0 : 0.0,
                                    trackH,
                                  );
                            return Stack(
                              alignment: Alignment.bottomCenter,
                              clipBehavior: Clip.hardEdge,
                              children: [
                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                      borderRadius:
                                          const BorderRadius.vertical(
                                        top: Radius.circular(7),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  height: fillH,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          const BorderRadius.vertical(
                                        top: Radius.circular(7),
                                      ),
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          color.withValues(alpha: 0.7),
                                          color,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (trackH >= 18)
                                  Positioned(
                                    top: 2,
                                    left: 2,
                                    right: 2,
                                    child: Text(
                                      m.current,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        height: 1,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.45),
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.78),
                          height: 1.05,
                        ),
                      ),
                      Text(
                        '${m.current}/${m.goal}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 7,
                          fontWeight: FontWeight.w600,
                          color: color.withValues(alpha: 0.95),
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Full-width color key under hero progress bars (actual values, no %).
class HomeHeroProgressLegend extends StatelessWidget {
  const HomeHeroProgressLegend({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!Get.isRegistered<HomeController>()) {
        return _legendRow(context, HomeTodayProgressSnapshot.empty);
      }
      final controller = Get.find<HomeController>();
      HomeTodayProgressSnapshot.watchReactiveValues(controller);
      final snap = HomeTodayProgressSnapshot.fromController(controller);
      return _legendRow(context, snap);
    });
  }

  Widget _legendRow(BuildContext context, HomeTodayProgressSnapshot snap) {
    const onHero = true;
    final colors = ActivityProgressRingPalette.ringColors(
      context,
      onDarkOverlay: onHero,
    );
    final fontSize = (10 * scale).clamp(8.5, 11.0);
    final valueSize = (10.5 * scale).clamp(9.0, 12.0);
    final med = MeditationDurationFormat.display(snap.meditationSec);

    final entries = [
      ('Calories', '${snap.totalBurnKcal}/${snap.calorieGoal}'),
      ('Meditation', '$med/${snap.meditationGoalMin}m'),
      (
        'Steps',
        '${HomeHeroTodayBars._compactSteps(snap.steps)}/${HomeHeroTodayBars._compactSteps(snap.stepGoal)}',
      ),
    ];

    return SizedBox(
      width: double.infinity,
      child: Row(
        children: List.generate(3, (i) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 3 * scale),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: (8 * scale).clamp(7.0, 9.0),
                    height: (8 * scale).clamp(7.0, 9.0),
                    decoration: BoxDecoration(
                      color: colors[i],
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4 * scale),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entries[i].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                        Text(
                          entries[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: valueSize,
                            fontWeight: FontWeight.w700,
                            color: colors[i],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}