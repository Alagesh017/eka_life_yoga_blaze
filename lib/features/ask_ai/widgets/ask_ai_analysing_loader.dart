import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import 'orb_ui.dart';

/// Full-page AI loader: body-scanning animation on black with a status line.
class AskAiAnalyzingLoader extends StatefulWidget {
  const AskAiAnalyzingLoader({
    super.key,
    this.messages = const [
      'Scanning your profile',
      'Analyzing your body',
      'Matching the right routines',
      'Preparing your suggestions',
    ],
  });

  final List<String> messages;

  @override
  State<AskAiAnalyzingLoader> createState() => _AskAiAnalyzingLoaderState();
}

class _AskAiAnalyzingLoaderState extends State<AskAiAnalyzingLoader>
    with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _intro;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              // Frame width is 0.62 x height, so cap the height by the width too.
              final frameH = math
                  .min(math.min(c.maxHeight - 150, 400.0), c.maxWidth / 0.62 * 0.9)
                  .clamp(220.0, 400.0)
                  .toDouble();

              return AnimatedBuilder(
                animation: Listenable.merge([_loop, _intro]),
                builder: (context, _) {
                  final t = _loop.value;
                  final intro = Curves.easeOutCubic.transform(_intro.value);
                  final msgIndex =
                      (t * widget.messages.length).floor() % widget.messages.length;

                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: intro,
                          child: Transform.scale(
                            scale: 0.92 + 0.08 * intro,
                            child: AiBodyScan(height: frameH),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity: intro,
                          child: Column(
                            children: [
                              SizedBox(
                                height: 24,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 450),
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.4),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                                  child: Text(
                                    widget.messages[msgIndex],
                                    key: ValueKey(msgIndex),
                                    style: GoogleFonts.poppins(
                                      color: Colors.white.withValues(alpha: 0.92),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Personalizing your routine',
                                style: GoogleFonts.poppins(
                                  color: Colors.white.withValues(alpha: 0.40),
                                  fontSize: 12,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 18),
                              _SweepBar(t: t),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SweepBar extends StatelessWidget {
  const _SweepBar({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final x = -1.0 + 2.4 * ((t * 5) % 1.0);
    return SizedBox(
      width: 132,
      height: 2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: Colors.white.withValues(alpha: 0.10)),
            ),
            Positioned.fill(
              child: FractionalTranslation(
                translation: Offset(x, 0),
                child: FractionallySizedBox(
                  widthFactor: 0.42,
                  alignment: Alignment.centerLeft,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.tealCyan.withValues(alpha: 0),
                          AppColors.tealCyan,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}