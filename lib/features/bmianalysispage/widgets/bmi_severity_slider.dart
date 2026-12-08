import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/bmi_controller.dart';

class BMISeveritySlider extends GetView<BMIController> {
  const BMISeveritySlider({super.key});

  @override
  Widget build(BuildContext context) {
    const double minBmi = 10.0;
    const double maxBmi = 50.0;

    const double totalRange = maxBmi - minBmi;
    const double greenRange = 18.5 - minBmi;
    const double yellowRange = 24.9 - 18.5;
    const double orangeRange = 29.9 - 24.9;
    const double redRange = maxBmi - 29.9;

    const double trackHeight = 6.0;
    const double thumbRadius = 5.5;

    final thumbColor =
        ProfileFlowTheme.isDark(context) ? AppColors.white : AppColors.black;
    final trackLineColor = ProfileFlowTheme.border(context);

    return Obx(() {
      final bmi = controller.state.bmi.value;
      final size = MediaQuery.of(context).size;
      final screenWidth = size.width;

      final clamped = bmi.clamp(minBmi, maxBmi);
      final pos = ((clamped - minBmi) / totalRange * screenWidth)
          .clamp(0.0, screenWidth - 90);

      return Column(
        children: [
          SizedBox(
            height: 70,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: SliderBackgroundPainter(color: trackLineColor),
                  ),
                ),
                Row(
                  children: [
                    Flexible(
                        flex: (greenRange / totalRange * 1000).toInt(),
                        child: Container(color: AppColors.green)),
                    Flexible(
                        flex: (yellowRange / totalRange * 1000).toInt(),
                        child: Container(color: AppColors.yellow)),
                    Flexible(
                        flex: (orangeRange / totalRange * 1000).toInt(),
                        child: Container(color: AppColors.orange)),
                    Flexible(
                        flex: (redRange / totalRange * 1000).toInt(),
                        child: Container(color: AppColors.red)),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: trackHeight,
                    thumbColor: thumbColor,
                    activeTrackColor: AppColors.transparent,
                    inactiveTrackColor: AppColors.transparent,
                    overlayColor: AppColors.transparent,
                    valueIndicatorColor: AppColors.teal700,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5.5, // was 6.0
                    ),
                  ),
                  child: Slider(
                    value: clamped,
                    min: minBmi,
                    max: maxBmi,
                    divisions: 40,
                    onChanged: (_) {},
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  left: pos,
                  top: 10,
                  child: _FrostedInfoPill(
                    text: 'BMI: ${clamped.toStringAsFixed(1)}',
                  ),
                ),
                Positioned(
                  left: pos + 90 / 2 - thumbRadius,
                  top: 33,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: thumbRadius * 2,
                    height: thumbRadius * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: thumbColor.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _LegendRow(
            labelColor: ProfileFlowTheme.bodyText(context),
            items: const [
              _LegendItem(color: AppColors.green, label: 'Under'),
              _LegendItem(color: AppColors.yellow, label: 'Normal'),
              _LegendItem(color: AppColors.orange, label: 'Over'),
              _LegendItem(color: AppColors.red, label: 'Obese'),
            ],
          ),
        ],
      );
    });
  }
}

class _FrostedInfoPill extends StatelessWidget {
  final String text;
  const _FrostedInfoPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: 90,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.black.withValues(alpha: 0.30),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.15)),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final List<_LegendItem> items;
  final Color labelColor;
  const _LegendRow({required this.items, required this.labelColor});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: items
          .map((e) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: e.color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(
                    e.label,
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: labelColor),
                  ),
                ],
              ))
          .toList(),
    );
  }
}

class _LegendItem {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});
}

class SliderBackgroundPainter extends CustomPainter {
  final Color color;
  SliderBackgroundPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
        Offset(0, size.height / 2), Offset(size.width, size.height / 2), paint);
  }

  @override
  bool shouldRepaint(covariant SliderBackgroundPainter oldDelegate) =>
      oldDelegate.color != color;
}
