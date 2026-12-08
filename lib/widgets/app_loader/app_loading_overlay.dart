import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../styles/themes/app_colors.dart';
import 'app_loading_dots.dart';

/// Full-screen transparent blur + 3-dot loader + text.
class AppLoadingOverlay extends StatefulWidget {
  const AppLoadingOverlay({
    super.key,
    required this.message,
    this.statusLines,
    this.blurSigma = 14,
  });

  final String message;
  final List<String>? statusLines;
  final double blurSigma;

  @override
  State<AppLoadingOverlay> createState() => _AppLoadingOverlayState();
}

class _AppLoadingOverlayState extends State<AppLoadingOverlay> {
  Timer? _rotateTimer;
  int _lineIndex = 0;

  @override
  void initState() {
    super.initState();
    final lines = widget.statusLines;
    if (lines != null && lines.length > 1) {
      _rotateTimer = Timer.periodic(const Duration(milliseconds: 2400), (_) {
        if (!mounted) return;
        setState(() => _lineIndex = (_lineIndex + 1) % lines.length);
      });
    }
  }

  @override
  void dispose() {
    _rotateTimer?.cancel();
    super.dispose();
  }

  String? get _subtitle {
    final lines = widget.statusLines;
    if (lines == null || lines.isEmpty) return null;
    return lines[_lineIndex % lines.length];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headlineColor = isDark ? AppColors.white : AppColors.teal900;
    final subtitleColor =
        isDark ? AppColors.teal200.withValues(alpha: 0.95) : AppColors.teal700;
    final textShadow = isDark
        ? [
            Shadow(
              color: AppColors.black.withValues(alpha: 0.65),
              blurRadius: 12,
            ),
          ]
        : [
            Shadow(
              color: AppColors.white.withValues(alpha: 0.85),
              blurRadius: 10,
            ),
            Shadow(
              color: AppColors.black.withValues(alpha: 0.12),
              blurRadius: 6,
            ),
          ];

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: widget.blurSigma,
                sigmaY: widget.blurSigma,
              ),
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLoadingDots(dotSize: 15, spacing: 14),
                  const SizedBox(height: 24),
                  Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: headlineColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      shadows: textShadow,
                    ),
                  ),
                  if (_subtitle != null) ...[
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 360),
                      child: Text(
                        _subtitle!,
                        key: ValueKey(_subtitle),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                          shadows: textShadow,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Drop into [Scaffold.body] while a page fetch runs.
class AppFullScreenLoader extends StatelessWidget {
  const AppFullScreenLoader({
    super.key,
    required this.message,
    this.statusLines,
  });

  final String message;
  final List<String>? statusLines;

  @override
  Widget build(BuildContext context) {
    return AppLoadingOverlay(
      message: message,
      statusLines: statusLines,
    );
  }
}
