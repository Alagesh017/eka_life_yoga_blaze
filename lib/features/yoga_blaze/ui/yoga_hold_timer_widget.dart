import 'dart:async';

import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga/yoga_calculation/calculation.dart';

/// Hold countdown — self-ticking once per second (does not rebuild with parent).
class YogaHoldTimerWidget extends StatefulWidget {
  const YogaHoldTimerWidget({super.key, required this.requiredSeconds});

  final int requiredSeconds;

  @override
  State<YogaHoldTimerWidget> createState() => _YogaHoldTimerWidgetState();
}

class _YogaHoldTimerWidgetState extends State<YogaHoldTimerWidget> {
  Timer? _tick;
  int _holdSeconds = 0;
  bool _holdRunning = false;

  void _syncFromStopwatch() {
    final running = Calculation.timer.isRunning;
    final s = running ? Calculation.timer.elapsed.inSeconds : 0;
    if (running == _holdRunning && s == _holdSeconds) return;
    setState(() {
      _holdRunning = running;
      _holdSeconds = s;
    });
  }

  @override
  void initState() {
    super.initState();
    _holdRunning = Calculation.timer.isRunning;
    _holdSeconds =
        _holdRunning ? Calculation.timer.elapsed.inSeconds : 0;
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      _syncFromStopwatch();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _holdRunning;
    final remainingHoldTime = widget.requiredSeconds - _holdSeconds;
    final progress = active
        ? (_holdSeconds / widget.requiredSeconds).clamp(0.0, 1.0)
        : 0.0;
    final showDone = active && remainingHoldTime <= 0;

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkTeal.withValues(alpha: 0.9),
            AppColors.teal900.withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.3),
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
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 90,
            height: 90,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4,
              backgroundColor: AppColors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                showDone
                    ? AppColors.green
                    : (active ? AppColors.orange : AppColors.white),
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                showDone
                    ? Icons.check_circle
                    : Icons.timer_outlined,
                color: showDone
                    ? AppColors.green
                    : AppColors.white.withValues(alpha: active ? 1 : 0.85),
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                showDone
                    ? 'Done'
                    : active
                        ? '${remainingHoldTime.clamp(0, widget.requiredSeconds)}s'
                        : '${widget.requiredSeconds}s',
                style: TextStyle(
                  color: showDone ? AppColors.green : AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  letterSpacing: 0.5,
                ),
              ),
              if (active && !showDone)
                Text(
                  'left',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else if (!active)
                Text(
                  'hold',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.55),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}