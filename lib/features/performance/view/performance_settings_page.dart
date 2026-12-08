import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../controller/performance_settings_controller.dart';
import '../helpers/performance_theme.dart';
import '../models/camera_performance_level.dart';
import '../widgets/performance_gauge.dart';

class PerformanceSettingsPage extends StatelessWidget {
  const PerformanceSettingsPage({super.key});

  PerformanceSettingsController get _controller =>
      Get.find<PerformanceSettingsController>();

  Future<void> _selectLevel(
    BuildContext context,
    CameraPerformanceLevel level,
  ) async {
    if (level == CameraPerformanceLevel.high &&
        _controller.level.value != CameraPerformanceLevel.high) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final heading = PerformanceTheme.headingText(dialogContext);
          final body = PerformanceTheme.bodyText(dialogContext);
          final surface = PerformanceTheme.cardSurface(dialogContext);

          return AlertDialog(
            backgroundColor: surface,
            title: Text(
              'High quality warning',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: heading,
              ),
            ),
            content: Text(
              'High camera quality may reduce performance or cause lag on some devices. Continue?',
              style: GoogleFonts.poppins(fontSize: 14, color: body),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(color: PerformanceTheme.mutedText(dialogContext)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  'Use High',
                  style: GoogleFonts.poppins(
                    color: AppColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        },
      );
      if (confirmed != true) return;
    }

    await _controller.setLevel(level);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PerformanceTheme.pageBackground(context),
      appBar: AppBar(
        backgroundColor: PerformanceTheme.cardSurface(context),
        foregroundColor: PerformanceTheme.headingText(context),
        elevation: 0,
        surfaceTintColor: AppColors.transparent,
        title: Text(
          'Performance',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: PerformanceTheme.headingText(context),
          ),
        ),
        iconTheme: IconThemeData(color: PerformanceTheme.headingText(context)),
      ),
      body: Obx(() {
        final selected = _controller.level.value;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Camera quality',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: PerformanceTheme.headingText(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose how the yoga camera balances quality and performance.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: PerformanceTheme.mutedText(context),
                ),
              ),
              const SizedBox(height: 24),
              PerformanceGauge(
                selected: selected,
                onSelected: (level) => _selectLevel(context, level),
              ),
              const SizedBox(height: 20),
              _LevelOptionCard(
                level: CameraPerformanceLevel.low,
                selected: selected,
                onTap: () => _selectLevel(context, CameraPerformanceLevel.low),
              ),
              const SizedBox(height: 12),
              _LevelOptionCard(
                level: CameraPerformanceLevel.medium,
                selected: selected,
                onTap: () => _selectLevel(context, CameraPerformanceLevel.medium),
              ),
              const SizedBox(height: 12),
              _LevelOptionCard(
                level: CameraPerformanceLevel.high,
                selected: selected,
                onTap: () => _selectLevel(context, CameraPerformanceLevel.high),
              ),
              if (selected == CameraPerformanceLevel.high) ...[
                const SizedBox(height: 16),
                _HighWarningBanner(),
              ],
              const SizedBox(height: 16),
              _PoseModelCard(level: selected),
              const SizedBox(height: 16),
              Text(
                'Theme and camera changes apply immediately where supported. '
                'Pose model loads the next time you open yoga practice.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: PerformanceTheme.mutedText(context),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _LevelOptionCard extends StatelessWidget {
  final CameraPerformanceLevel level;
  final CameraPerformanceLevel selected;
  final VoidCallback onTap;

  const _LevelOptionCard({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = level == selected;

    return Material(
      color: PerformanceTheme.cardSurface(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? PerformanceTheme.selectedText(context)
                  : PerformanceTheme.border(context),
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: PerformanceTheme.selectedText(context),
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level.label,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: PerformanceTheme.headingText(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      level.description,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        height: 1.4,
                        color: PerformanceTheme.bodyText(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PoseModelCard extends StatelessWidget {
  const _PoseModelCard({required this.level});

  final CameraPerformanceLevel level;

  @override
  Widget build(BuildContext context) {
  final lite = level == CameraPerformanceLevel.low;
  final modelName =
      lite ? 'pose_landmarker_lite.task' : 'pose_landmarker_full.task';
  final modelLabel = lite ? 'Lite (faster)' : 'Full (higher accuracy)';

  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: PerformanceTheme.cardSurface(context),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: PerformanceTheme.border(context)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.model_training_outlined,
          color: PerformanceTheme.selectedText(context),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pose detection model',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PerformanceTheme.headingText(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$modelLabel — assets/modal/$modelName',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  height: 1.4,
                  color: PerformanceTheme.bodyText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  }
}

class _HighWarningBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PerformanceTheme.warningSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PerformanceTheme.warningBorder(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: PerformanceTheme.warningText(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'High quality is enabled. Performance may be lower depending on your device.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                height: 1.4,
                color: PerformanceTheme.warningText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
