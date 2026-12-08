import 'package:flutter/material.dart';

import '../../styles/themes/app_colors.dart';

/// Three staggered dots with distinct brand colors (teal → cyan → gold).
class AppLoadingDots extends StatefulWidget {
  const AppLoadingDots({
    super.key,
    this.dotSize = 14,
    this.spacing = 12,
  });

  const AppLoadingDots.compact({super.key})
      : dotSize = 7,
        spacing = 5;

  final double dotSize;
  final double spacing;

  @override
  State<AppLoadingDots> createState() => _AppLoadingDotsState();
}

class _AppLoadingDotsState extends State<AppLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _colors = [
    AppColors.teal600,
    AppColors.primaryColor,
    AppColors.amberAccent,
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: widget.dotSize * 2.6,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (index) {
              final phase = (_controller.value + index * 0.22) % 1.0;
              final lift = Curves.easeInOut.transform(
                phase < 0.5 ? phase * 2 : (1 - phase) * 2,
              );
              final scale = 0.82 + lift * 0.38;
              final dy = -lift * widget.dotSize * 0.85;

              return Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: widget.dotSize,
                      height: widget.dotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _colors[index],
                        boxShadow: [
                          BoxShadow(
                            color: _colors[index].withValues(
                              alpha: isDark ? 0.55 : 0.35,
                            ),
                            blurRadius: 10 + lift * 6,
                            spreadRadius: lift * 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
