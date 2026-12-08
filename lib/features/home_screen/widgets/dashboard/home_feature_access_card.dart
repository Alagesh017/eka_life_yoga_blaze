import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';

/// Full-width home promo card (same layout language as [YogaDayAccessCard]).
class HomeFeatureAccessCard extends StatefulWidget {
  static const double cardHeight = 200.0;
  static const _playYellow = Color(0xFFFFD700);

  final String imageAsset;
  final String title;
  final String? subtitle;
  final Alignment contentAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final EdgeInsets contentPadding;
  final VoidCallback onTap;
  final bool showPlayButton;

  const HomeFeatureAccessCard({
    super.key,
    required this.imageAsset,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.contentAlignment = Alignment.centerLeft,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.contentPadding = const EdgeInsets.fromLTRB(22, 18, 16, 18),
    this.showPlayButton = true,
  });

  @override
  State<HomeFeatureAccessCard> createState() => _HomeFeatureAccessCardState();
}

class _HomeFeatureAccessCardState extends State<HomeFeatureAccessCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        elevation: 3,
        shadowColor: AppColors.primaryColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: SizedBox(
            height: HomeFeatureAccessCard.cardHeight,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  widget.imageAsset,
                  fit: BoxFit.cover,
                  alignment: widget.contentAlignment == Alignment.centerRight
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF0D1B2A),
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.white.withValues(alpha: 0.5),
                      size: 48,
                    ),
                  ),
                ),
                Padding(
                  padding: widget.contentPadding,
                  child: Align(
                    alignment: widget.contentAlignment,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: widget.crossAxisAlignment,
                      children: [
                        _ShimmerTitle(
                          animation: _anim,
                          text: widget.title,
                          textAlign: widget.crossAxisAlignment ==
                                  CrossAxisAlignment.end
                              ? TextAlign.right
                              : TextAlign.left,
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            widget.subtitle!,
                            textAlign: widget.crossAxisAlignment ==
                                    CrossAxisAlignment.end
                                ? TextAlign.right
                                : TextAlign.left,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white.withValues(alpha: 0.95),
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (widget.showPlayButton) ...[
                          const SizedBox(height: 14),
                          _RunningBorderPlayButton(animation: _anim),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShimmerTitle extends StatelessWidget {
  const _ShimmerTitle({
    required this.animation,
    required this.text,
    required this.textAlign,
  });

  final Animation<double> animation;
  final String text;
  final TextAlign textAlign;

  static const _shimmerColors = [
    Color(0xFFFFFFFF),
    Color(0xFFFFF3B0),
    Color(0xFFFFD700),
    Color(0xFF80FFEA),
    Color(0xFFFFFFFF),
    Color(0xFFFFAB00),
    Color(0xFFFFFFFF),
  ];

  @override
  Widget build(BuildContext context) {
    final textStyle = GoogleFonts.poppins(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.1,
      letterSpacing: -0.3,
      color: AppColors.white,
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final slide = animation.value * 2.4 - 0.7;
        return Stack(
          alignment: textAlign == TextAlign.right
              ? Alignment.centerRight
              : Alignment.centerLeft,
          children: [
            Text(
              text,
              textAlign: textAlign,
              style: textStyle.copyWith(
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(slide - 1.2, 0),
                  end: Alignment(slide + 1.2, 0),
                  colors: _shimmerColors,
                  stops: const [0.0, 0.15, 0.32, 0.5, 0.62, 0.82, 1.0],
                  tileMode: TileMode.mirror,
                ).createShader(bounds);
              },
              child: Text(text, textAlign: textAlign, style: textStyle),
            ),
          ],
        );
      },
    );
  }
}

class _RunningBorderPlayButton extends StatelessWidget {
  const _RunningBorderPlayButton({required this.animation});

  final Animation<double> animation;

  static const _size = 76.0;
  static const _borderWidth = 3.5;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: animation.value * math.pi * 2,
                child: Container(
                  width: _size,
                  height: _size,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        HomeFeatureAccessCard._playYellow,
                        Color(0xFFFFAB00),
                        Colors.transparent,
                        Colors.transparent,
                        HomeFeatureAccessCard._playYellow,
                      ],
                      stops: [0.0, 0.1, 0.38, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
              Container(
                width: _size - (_borderWidth * 2),
                height: _size - (_borderWidth * 2),
                decoration: const BoxDecoration(
                  color: Colors.black,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: HomeFeatureAccessCard._playYellow,
                  size: 40,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
