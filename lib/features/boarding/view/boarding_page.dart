import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../controller/boarding_controller.dart';

/// Onboarding keeps a dark photo overlay, so text is always white.
const Color _kOnboardingText = AppColors.white;

ThemeData _boardingOverlayTheme() {
  const fg = _kOnboardingText;
  final base = GoogleFonts.poppinsTextTheme();
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.tealCyan,
      onSurface: fg,
      onPrimary: fg,
      surface: Colors.transparent,
    ),
    textTheme: base.apply(bodyColor: fg, displayColor: fg),
    primaryTextTheme: base.apply(bodyColor: fg, displayColor: fg),
    iconTheme: const IconThemeData(color: fg),
    primaryIconTheme: const IconThemeData(color: fg),
  );
}

class BoardingPage extends StatefulWidget {
  const BoardingPage({super.key});

  @override
  State<BoardingPage> createState() => _BoardingPageState();
}

class _BoardingPageState extends State<BoardingPage> {
  final BoardingController controller = Get.find<BoardingController>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    controller.prepareAssets(context);
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return Scaffold(
      backgroundColor: AppColors.brandNavy,
      body: Theme(
        data: _boardingOverlayTheme(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Hero photo (slide + slow zoom)
            Obx(
              () => _OnboardingHeroImage(
                imageAsset: controller.activeSlide.imageAsset,
                transitionDuration: BoardingController.slideTransitionDuration,
              ),
            ),

            // 2. Dark gradient for legibility
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x80000000),
                    Color(0x1A000000),
                    Color(0xB3000000),
                    Color(0xF5000000),
                  ],
                  stops: [0.0, 0.32, 0.70, 1.0],
                ),
              ),
            ),

            // 3. AI aurora glow + scanning beam
            const _AiBackdrop(),

            // 4. Content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _BrandPill(),
                    const Spacer(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Obx(
                        () => _AiInsightCard(
                          step: controller.currentPage.value,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Obx(
                      () => _OnboardingCopyBlock(
                        step: controller.currentPage.value,
                        total: BoardingController.slides.length,
                        title: controller.activeSlide.title,
                        subtitle: controller.activeSlide.subtitle,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Obx(
                      () => _PageIndicators(
                        count: BoardingController.slides.length,
                        index: controller.currentPage.value,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Obx(
                      () => _AiCtaButton(
                        label: controller.isLastPage
                            ? 'Begin Your Practice'
                            : 'Continue',
                        isLast: controller.isLastPage,
                        onPressed: controller.isTransitioning.value
                            ? null
                            : controller.nextOrFinish,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero image
// ─────────────────────────────────────────────────────────────────────────────

class _OnboardingHeroImage extends StatelessWidget {
  const _OnboardingHeroImage({
    required this.imageAsset,
    required this.transitionDuration,
  });

  final String imageAsset;
  final Duration transitionDuration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: transitionDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final slide = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved);
        return ClipRect(
          child: SlideTransition(
            position: slide,
            child: FadeTransition(opacity: curved, child: child),
          ),
        );
      },
      child: _KenBurns(
        key: ValueKey<String>(imageAsset),
        child: Image.asset(
          imageAsset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}

class _KenBurns extends StatelessWidget {
  const _KenBurns({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 1.0, end: 1.12),
      duration: const Duration(seconds: 14),
      curve: Curves.easeInOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AI backdrop: drifting aurora blobs + vertical scanning beam
// ─────────────────────────────────────────────────────────────────────────────

class _AiBackdrop extends StatefulWidget {
  const _AiBackdrop();

  @override
  State<_AiBackdrop> createState() => _AiBackdropState();
}

class _AiBackdropState extends State<_AiBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _blob(Color color, double size, Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.30), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final a = _c.value * 2 * math.pi;
          final scan = (_c.value * 2) % 1.0; // sweeps twice per cycle
          final scanOpacity = math.sin(scan * math.pi); // fade at both ends

          return Stack(
            fit: StackFit.expand,
            children: [
              _blob(
                AppColors.tealCyan,
                320,
                Alignment(-0.9 + 0.35 * math.sin(a), -0.55 + 0.25 * math.cos(a)),
              ),
              _blob(
                const Color(0xFF7C5CFF),
                280,
                Alignment(0.95 + 0.2 * math.cos(a), 0.1 + 0.3 * math.sin(a)),
              ),
              // Scanning beam
              Align(
                alignment: Alignment(0, -1 + 2 * scan),
                child: Opacity(
                  opacity: (scanOpacity * 0.55).clamp(0.0, 1.0),
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.tealCyan.withValues(alpha: 0),
                          AppColors.tealCyan,
                          AppColors.tealCyan.withValues(alpha: 0),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.tealCyan.withValues(alpha: 0.7),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Brand pill
// ─────────────────────────────────────────────────────────────────────────────

class _BrandPill extends StatelessWidget {
  const _BrandPill();

  @override
  Widget build(BuildContext context) {
    return _StaggerIn(
      delay: const Duration(milliseconds: 150),
      duration: const Duration(milliseconds: 700),
      offsetY: -12,
      child: _Glass(
        radius: 30,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.self_improvement_rounded,
              size: 18,
              color: AppColors.tealCyan,
            ),
            const SizedBox(width: 8),
            Text(
              'Eka Life Yoga',
              style: GoogleFonts.poppins(
                color: _kOnboardingText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.tealCyan.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'AI',
                style: GoogleFonts.poppins(
                  color: AppColors.tealCyan,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frosted-glass container.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.radius = 20,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AI insight card (floating, typewriter text, animated score)
// ─────────────────────────────────────────────────────────────────────────────

class _InsightData {
  const _InsightData(this.message, this.metric, this.value);
  final String message;
  final String metric;
  final int value;
}

class _AiInsightCard extends StatelessWidget {
  const _AiInsightCard({required this.step});

  final int step;

  static const List<_InsightData> _data = [
    _InsightData('Analysing your goals…', 'Personalisation', 92),
    _InsightData('Tracking posture in real time…', 'Alignment accuracy', 96),
    _InsightData('Building your adaptive plan…', 'Plan readiness', 100),
  ];

  @override
  Widget build(BuildContext context) {
    final data = _data[step % _data.length];

    return _StaggerIn(
      delay: const Duration(milliseconds: 400),
      duration: const Duration(milliseconds: 800),
      offsetY: 16,
      child: _Floating(
        child: SizedBox(
          width: 252,
          child: _Glass(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topLeft,
                children: [...previous, if (current != null) current],
              ),
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: _InsightBody(key: ValueKey<int>(step), data: data),
            ),
          ),
        ),
      ),
    );
  }
}

class _InsightBody extends StatelessWidget {
  const _InsightBody({super.key, required this.data});

  final _InsightData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const _PulseDot(),
            const SizedBox(width: 8),
            Text(
              'AI COACH  ·  LIVE',
              style: GoogleFonts.poppins(
                color: AppColors.tealCyan,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.auto_awesome_rounded,
              size: 14,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Typewriter(
          text: data.message,
          style: GoogleFonts.poppins(
            color: _kOnboardingText,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                data.metric,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: _kOnboardingText.withValues(alpha: 0.7),
                  fontSize: 11.5,
                ),
              ),
            ),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: data.value),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                '$v%',
                style: GoogleFonts.poppins(
                  color: _kOnboardingText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: data.value / 100),
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(
              children: [
                Container(
                  height: 5,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  child: Container(
                    height: 5,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.tealCyan, Color(0xFF7C5CFF)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Typewriter extends StatelessWidget {
  const _Typewriter({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: text.length),
      duration: Duration(milliseconds: 350 + text.length * 38),
      builder: (context, n, _) {
        final done = n >= text.length;
        return Text(
          done ? text : '${text.substring(0, n)}▍',
          style: style,
        );
      },
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 14,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 6 + 8 * _c.value,
                height: 6 + 8 * _c.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.tealCyan
                      .withValues(alpha: 0.5 * (1 - _c.value)),
                ),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.tealCyan,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Gentle up/down floating motion.
class _Floating extends StatefulWidget {
  const _Floating({required this.child});

  final Widget child;

  @override
  State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends State<_Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(offset: Offset(0, -5 + 10 * t), child: child);
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Copy block (staggered entrance)
// ─────────────────────────────────────────────────────────────────────────────

class _OnboardingCopyBlock extends StatelessWidget {
  const _OnboardingCopyBlock({
    required this.step,
    required this.total,
    required this.title,
    required this.subtitle,
  });

  final int step;
  final int total;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 160),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) {
          return SizedBox(
            width: double.infinity,
            child: Stack(
              alignment: Alignment.topLeft,
              clipBehavior: Clip.none,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
          );
        },
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: Column(
          key: ValueKey<String>('$title|$subtitle'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _StaggerIn(
              delay: Duration.zero,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 24,
                    height: 2,
                    decoration: BoxDecoration(
                      color: AppColors.tealCyan,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '0${step + 1}  /  0$total',
                    style: GoogleFonts.poppins(
                      color: AppColors.tealCyan,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _StaggerIn(
              delay: const Duration(milliseconds: 90),
              child: ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  colors: [Colors.white, Color(0xFFBFF6FF)],
                ).createShader(rect),
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _StaggerIn(
              delay: const Duration(milliseconds: 200),
              child: Text(
                subtitle,
                style: GoogleFonts.poppins(
                  color: _kOnboardingText.withValues(alpha: 0.78),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fade + slide entrance with a delay (no extra packages needed).
class _StaggerIn extends StatelessWidget {
  const _StaggerIn({
    required this.child,
    required this.delay,
    this.duration = const Duration(milliseconds: 550),
    this.offsetY = 18,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final total = delay + duration;
    final begin = total.inMilliseconds == 0
        ? 0.0
        : delay.inMilliseconds / total.inMilliseconds;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: Interval(begin, 1.0, curve: Curves.easeOutCubic),
      builder: (context, t, child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page indicators
// ─────────────────────────────────────────────────────────────────────────────

class _PageIndicators extends StatelessWidget {
  const _PageIndicators({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          margin: EdgeInsets.only(right: i < count - 1 ? 8 : 0),
          height: 4,
          width: active ? 36 : 14,
          decoration: BoxDecoration(
            color: active
                ? AppColors.tealCyan
                : _kOnboardingText.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(4),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.tealCyan.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ]
                : const [],
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Full-width AI CTA button (text never truncates)
// ─────────────────────────────────────────────────────────────────────────────

class _AiCtaButton extends StatefulWidget {
  const _AiCtaButton({
    required this.label,
    required this.isLast,
    required this.onPressed,
  });

  final String label;
  final bool isLast;
  final VoidCallback? onPressed;

  @override
  State<_AiCtaButton> createState() => _AiCtaButtonState();
}

class _AiCtaButtonState extends State<_AiCtaButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  bool _pressed = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const radius = 18.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.65,
          duration: const Duration(milliseconds: 200),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final pulse = Curves.easeInOut
                  .transform((math.sin(_c.value * 2 * math.pi) + 1) / 2);
              final shimmerX = -1.8 + 3.6 * _c.value;
              final nudge = 3 * math.sin(_c.value * 2 * math.pi * 2);

              return Container(
                height: 58,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [AppColors.tealCyan, Color(0xFF5B8CFF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.tealCyan
                          .withValues(alpha: 0.18 + 0.22 * pulse),
                      blurRadius: 14 + 14 * pulse,
                      spreadRadius: 0.5 + 2 * pulse,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Shimmer sweep
                      Align(
                        alignment: Alignment(shimmerX, 0),
                        child: FractionallySizedBox(
                          widthFactor: 0.28,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(alpha: 0.35),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Label + icon
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.3),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            ),
                            child: FittedBox(
                              key: ValueKey<String>(widget.label),
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: GoogleFonts.poppins(
                                      color: AppColors.brandNavy,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Transform.translate(
                                    offset: Offset(nudge, 0),
                                    child: Icon(
                                      widget.isLast
                                          ? Icons.auto_awesome_rounded
                                          : Icons.arrow_forward_rounded,
                                      size: 20,
                                      color: AppColors.brandNavy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}