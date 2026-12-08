import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';

class YogaDashboard extends StatelessWidget {
  final double totalKcal;
  final int totalHoldTime;
  final List<double> monthlyKcalData;
  final List<int> monthlyHoldTimeData;
  final List<String> monthLabels;
  final bool compact;

  const YogaDashboard({
    super.key,
    required this.totalKcal,
    required this.totalHoldTime,
    required this.monthlyKcalData,
    required this.monthlyHoldTimeData,
    required this.monthLabels,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.white, AppColors.white.withValues(alpha: 0.98)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: AppColors.black12, blurRadius: 8, offset: Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withValues(alpha: 0.05  ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.deepOrange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.local_fire_department,
                            color: AppColors.deepOrange, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Monthly Kcal',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: compact ? 12 : 13),
                                overflow: TextOverflow.ellipsis),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: totalKcal),
                              duration: const Duration(milliseconds: 800),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(value.toStringAsFixed(1),
                                      style: TextStyle(
                                          fontSize: compact ? 16 : 18,
                                          color: AppColors.deepOrange,
                                          fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.visible),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.blue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.indigo.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.access_time_filled,
                            color: AppColors.indigo, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Yoga Hold Time',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: compact ? 12 : 13),
                                overflow: TextOverflow.ellipsis),
                            TweenAnimationBuilder<double>(
                              tween: Tween(
                                  begin: 0.0, end: totalHoldTime.toDouble()),
                              duration: const Duration(milliseconds: 700),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                final secs = value.round();
                                return FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(_formatHoldTime(secs),
                                      style: TextStyle(
                                          fontSize: compact ? 16 : 18,
                                          color: AppColors.indigo,
                                          fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.visible),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Monthly Kcal Burn Trend',
              style: TextStyle(
                  fontWeight: FontWeight.w600, fontSize: compact ? 13 : 15)),
          const SizedBox(height: 8),
          SizedBox(
            height: compact ? 140 : 200,
            child: monthlyKcalData.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bar_chart,
                            size: compact ? 28 : 36,
                            color: AppColors.grey.withValues(alpha: 0.4)),
                        const SizedBox(height: 8),
                        Text('No data available',
                            style: TextStyle(
                                color: AppColors.grey.withValues(alpha: 0.6),
                                fontSize: compact ? 12 : 14)),
                      ],
                    ),
                  )
                : _AnimatedBarChart(
                    monthlyKcalData: monthlyKcalData,
                    monthLabels: monthLabels,
                    compact: compact,
                  ),
          ),
        ],
      ),
    );
  }

  static String _formatHoldTime(int seconds) {
    if (seconds < 60) return '$seconds sec';
    final mins = seconds ~/ 60;
    final rem = seconds % 60;
    return '${mins}m ${rem.toString().padLeft(2, '0')}s';
  }
}

class _AnimatedBarChart extends StatelessWidget {
  final List<double> monthlyKcalData;
  final List<String> monthLabels;
  final bool compact;

  const _AnimatedBarChart({
    required this.monthlyKcalData,
    required this.monthLabels,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: LayoutBuilder(builder: (context, constraints) {
        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, progress, child) {
            return CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _BarChartPainter(
                data: monthlyKcalData,
                labels: monthLabels,
                progress: progress,
                compact: compact,
              ),
            );
          },
        );
      }),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<double> data;
  final List<String> labels;
  final double progress;
  final bool compact;

  _BarChartPainter(
      {required this.data,
      required this.labels,
      required this.progress,
      this.compact = false});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    final paddingLeft = compact ? 28.0 : 36.0;
    final paddingBottom = compact ? 22.0 : 28.0;
    final chartWidth = size.width - paddingLeft - 8.0;
    final chartHeight = size.height - paddingBottom - 8.0;

    // Draw horizontal grid lines
    final gridPaint = Paint()..color = AppColors.grey.withValues(alpha: 0.2);
    const gridCount = 4;
    for (int i = 0; i <= gridCount; i++) {
      final y = 8.0 + (chartHeight * i / gridCount);
      canvas.drawLine(Offset(paddingLeft, y),
          Offset(paddingLeft + chartWidth, y), gridPaint);
    }

    final maxVal = data.isNotEmpty ? data.reduce((a, b) => a > b ? a : b) : 1.0;
    final safeMax = (maxVal * 1.2).clamp(1.0, double.infinity);

    // Draw bars
    final barCount = data.length;
    if (barCount == 0) return;
    final barSpacing = compact ? 8.0 : 12.0;
    final totalSpacing = barSpacing * (barCount + 1);
    final barWidth = (chartWidth - totalSpacing) / barCount;

    for (int i = 0; i < barCount; i++) {
      final x = paddingLeft + barSpacing + i * (barWidth + barSpacing);
      final normalized = (data[i] / safeMax).clamp(0.0, 1.0) * progress;
      final barTop = 8.0 + (chartHeight * (1 - normalized));
      final rect = Rect.fromLTWH(x, barTop, barWidth, chartHeight * normalized);

      // Gradient fill
      const gradient = LinearGradient(
        colors: [AppColors.orange, AppColors.deepOrange],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
      paint.shader = gradient.createShader(rect);
      final r = RRect.fromRectAndRadius(rect, Radius.circular(compact ? 4 : 6));
      canvas.drawRRect(r, paint);

      // Draw value above bar
      final valueText = data[i].toStringAsFixed(0);
      textPainter.text = TextSpan(
          text: valueText,
          style: TextStyle(
              fontSize: compact ? 9 : 10,
              color: AppColors.black90,
              fontWeight: FontWeight.w600));
      textPainter.layout();
      final valueX = x + (barWidth - textPainter.width) / 2;
      final valueY = barTop - textPainter.height - 4;
      if (valueY > 0) textPainter.paint(canvas, Offset(valueX, valueY));

      // Draw label
      final label = labels.length > i ? labels[i] : '';
      textPainter.text = TextSpan(
          text: label,
          style: TextStyle(fontSize: compact ? 9 : 10, color: AppColors.grey));
      textPainter.layout(maxWidth: barWidth + 8);
      final labelX = x + (barWidth - textPainter.width) / 2;
      textPainter.paint(canvas, Offset(labelX, 8.0 + chartHeight + 4));
    }

    // Draw left axis numbers (simple)
    final leftTextStyle =
        TextStyle(fontSize: compact ? 9 : 10, color: AppColors.grey);
    for (int i = 0; i <= gridCount; i++) {
      final value = (safeMax * (gridCount - i) / gridCount).round();
      textPainter.text = TextSpan(text: value.toString(), style: leftTextStyle);
      textPainter.layout();
      final y = 8.0 + (chartHeight * i / gridCount) - textPainter.height / 2;
      textPainter.paint(canvas, Offset(4, y));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.labels != labels ||
        oldDelegate.progress != progress;
  }
}
