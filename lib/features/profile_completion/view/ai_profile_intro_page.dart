import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/core/auth/app_session_bootstrap.dart';
import '../../../app/core/auth/session_auth_gate.dart';
import '../../../app/core/auth/token_refresh_starter.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/services/logged_in_access_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../yoga/home_screen.dart';
import '../navigation/profile_completion_navigation.dart';
import '../profile_completion_status.dart';

/// Brand-aware palette for light / dark intro.
class _IntroPalette {
  const _IntroPalette(this.isDark);

  final bool isDark;

  Color get scaffold =>
      isDark ? AppColors.scaffoldDark : AppColors.scaffoldLight;

  Color get primaryText =>
      isDark ? AppColors.textOnDark : AppColors.textOnLight;

  Color get secondaryText =>
      isDark ? AppColors.textOnDarkMuted : AppColors.textBody;

  Color get orbLine => isDark
      ? AppColors.textOnDark.withValues(alpha: 0.14)
      : AppColors.deepIndigo.withValues(alpha: 0.12);

  Color get skipBorder =>
      isDark ? AppColors.textOnDark.withValues(alpha: 0.24) : AppColors.borderLight;

  List<Color> get accentGradient => const [
        AppColors.lavenderPurple,
        AppColors.tealCyan,
        AppColors.electricBlue,
        AppColors.lavenderPurple,
      ];
}

/// Intro screen shown before the profile wizard (brand colors, adaptive theme).
class AiProfileIntroPage extends StatefulWidget {
  const AiProfileIntroPage({super.key});

  @override
  State<AiProfileIntroPage> createState() => _AiProfileIntroPageState();
}

class _AiProfileIntroPageState extends State<AiProfileIntroPage>
    with TickerProviderStateMixin {
  // Seamless looping clock (all motion uses whole-number multiples of it).
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  // One-time entrance sequence.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  @override
  void initState() {
    super.initState();
    unawaited(AppSessionBootstrap.ensurePrefsMatchTokens());
    _loop.repeat();
    _intro.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect "reduce motion" accessibility setting.
    if (MediaQuery.of(context).disableAnimations) {
      _loop.stop();
      _loop.value = 0.2;
      _intro.value = 1;
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  Future<void> _onSkip() async {
    await ProfileCompletionStatus.markIntroSkipped();
    await Globals.sharedPreferences.setBool('isLoggedIn', true);
    await SessionAuthGate.ensureFreshAccessToken();
    TokenRefreshStarter.startTokenRefreshService();
    LoggedInAccessPermissions.scheduleAfterAuthHomeLanding();
    if (!mounted) return;
    Get.offAll(() => const HomeScreen());
  }

  Future<void> _onGetStarted() async {
    HapticFeedback.mediumImpact();
    await ProfileCompletionNavigation.beginWizardFromStart(clearStack: true);
  }

  double _p(double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    final v = ((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  Widget _reveal(double p, Widget child, {double dy = 26}) => Opacity(
        opacity: p.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - p) * dy), child: child),
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _IntroPalette(isDark);

    return Scaffold(
      backgroundColor: palette.scaffold,
      body: AnimatedBuilder(
        animation: Listenable.merge([_loop, _intro]),
        builder: (context, _) {
          final t = _loop.value;

          return Stack(
            children: [
              // Aurora glow
              Positioned.fill(
                child: CustomPaint(
                  painter: _AuroraPainter(t: t, isDark: isDark),
                ),
              ),
              // Floating particles
              Positioned.fill(
                child: CustomPaint(
                  painter: _ParticlePainter(t: t, isDark: isDark),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---------- ORB ----------
                      Expanded(
                        child: Center(
                          child: LayoutBuilder(
                            builder: (context, c) {
                              final size = math.min(
                                math.min(c.maxWidth, c.maxHeight),
                                320.0,
                              );
                              final p = _p(0.0, 0.55, Curves.easeOutBack);
                              final pulse =
                                  0.5 + 0.5 * math.sin(t * math.pi * 2 * 3);
                              return Opacity(
                                opacity: _p(0.0, 0.35).clamp(0.0, 1.0),
                                child: Transform.scale(
                                  scale: 0.55 + 0.45 * p,
                                  child: SizedBox(
                                    width: size,
                                    height: size,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CustomPaint(
                                          size: Size(size, size),
                                          painter:
                                              _OrbPainter(t: t, isDark: isDark),
                                        ),
                                        Transform.rotate(
                                          angle: math.sin(t * math.pi * 2) * 0.12,
                                          child: Transform.scale(
                                            scale: 1 + 0.08 * pulse,
                                            child: Icon(
                                              Icons.auto_awesome,
                                              size: size * 0.15,
                                              color: AppColors.white,
                                              shadows: [
                                                Shadow(
                                                  color: AppColors.tealCyan
                                                      .withValues(alpha: 0.95),
                                                  blurRadius: 18,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // ---------- AI PROCESS BADGE ----------
                      _reveal(
                        _p(0.32, 0.72),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.tealCyan.withValues(
                                alpha: isDark ? 0.45 : 0.35,
                              ),
                            ),
                            color: AppColors.tealCyan.withValues(
                              alpha: isDark ? 0.12 : 0.08,
                            ),
                          ),
                          child: Text(
                            'AI PROCESS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: isDark
                                  ? AppColors.tealCyan
                                  : AppColors.deepIndigo,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ---------- HEADLINE ----------
                      _reveal(
                        _p(0.38, 0.85),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (rect) {
                            final s = 4.0 * ((t * 2) % 1.0);
                            return LinearGradient(
                              begin: Alignment(-1 + s, 0),
                              end: Alignment(1 + s, 0),
                              tileMode: TileMode.mirror,
                              colors: palette.accentGradient,
                            ).createShader(rect);
                          },
                          child: Text(
                            'Get your perfect routine',
                            style: TextStyle(
                              fontSize: 32,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ---------- SUBTEXT ----------
                      _reveal(
                        _p(0.48, 0.92),
                        Text(
                          'by completing your profile details — height, weight, '
                          'BMI, BMR, body shape, and schedule — so our AI can '
                          'build a plan made for you.',
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: palette.secondaryText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      _reveal(
                        _p(0.55, 1.0),
                        _AiDetailChips(isDark: isDark),
                      ),
                      const SizedBox(height: 22),

                      // ---------- ACTIONS ----------
                      _reveal(
                        _p(0.65, 1.0),
                        SizedBox(
                          height: 56,
                          width: double.infinity,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _onSkip,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: palette.secondaryText,
                                    side: BorderSide(color: palette.skipBorder),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text(
                                    'Skip now',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: _GetStartedButton(
                                  t: t,
                                  onTap: _onGetStarted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        dy: 36,
                      ),
                    ],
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

class _AiDetailChips extends StatelessWidget {
  const _AiDetailChips({required this.isDark});

  final bool isDark;

  static const _labels = [
    'Height',
    'Weight',
    'BMI',
    'BMR',
    'Body shape',
    'Schedule',
  ];

  @override
  Widget build(BuildContext context) {
    final chipFg =
        isDark ? AppColors.textOnDarkMuted : AppColors.deepIndigo;
    final chipBg = isDark
        ? AppColors.textOnDark.withValues(alpha: 0.08)
        : AppColors.deepIndigo.withValues(alpha: 0.06);
    final chipBorder = isDark
        ? AppColors.textOnDark.withValues(alpha: 0.2)
        : AppColors.borderLight;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in _labels)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: chipBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: chipBorder),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: chipFg,
              ),
            ),
          ),
      ],
    );
  }
}

// ===========================================================================
// GET STARTED BUTTON — gradient, pulsing glow, light sweep, press feedback
// ===========================================================================
class _GetStartedButton extends StatefulWidget {
  const _GetStartedButton({required this.t, required this.onTap});

  final double t;
  final VoidCallback onTap;

  @override
  State<_GetStartedButton> createState() => _GetStartedButtonState();
}

class _GetStartedButtonState extends State<_GetStartedButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final glow = 0.5 + 0.5 * math.sin(widget.t * math.pi * 2 * 3);
    final sweep = -1.6 + 3.2 * ((widget.t * 3) % 1.0);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          height: double.infinity,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: AppColors.onboardingCtaGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.lavenderPurple.withValues(alpha: 0.22 + 0.18 * glow),
                blurRadius: 20 + 12 * glow,
                spreadRadius: 0.5 + 1.2 * glow,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // light sweep
                Positioned.fill(
                  child: FractionalTranslation(
                    translation: Offset(sweep, 0),
                    child: FractionallySizedBox(
                      widthFactor: 0.35,
                      child: Transform(
                        transform: Matrix4.skewX(-0.35),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.white.withValues(alpha: 0),
                                AppColors.white.withValues(alpha: 0.38),
                                AppColors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Get started',
                      style: TextStyle(
                        color: AppColors.deepIndigo,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Transform.translate(
                      offset: Offset(3 * glow, 0),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: AppColors.deepIndigo,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ORB — rotating sweep ring, ticks, orbiting nodes + neural links, pulsing core
// ===========================================================================
class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.t, required this.isDark});

  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final tau = math.pi * 2;
    final pulse = 0.5 + 0.5 * math.sin(t * tau * 3);

    final lineColor = isDark
        ? AppColors.textOnDark.withValues(alpha: 0.14)
        : AppColors.deepIndigo.withValues(alpha: 0.12);

    // Halo
    canvas.drawCircle(
      c,
      r * (0.95 + 0.05 * pulse),
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.tealCyan.withValues(alpha: isDark ? 0.34 : 0.26),
            AppColors.tealCyan.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = lineColor;
    canvas.drawCircle(c, r * 0.97, ringPaint);
    canvas.drawCircle(c, r * 0.76, ringPaint);
    canvas.drawCircle(c, r * 0.55, ringPaint);

    // Rotating tick marks on outer ring
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = lineColor.withValues(alpha: isDark ? 0.4 : 0.32);
    const ticks = 72;
    final tickRot = t * tau;
    for (var i = 0; i < ticks; i++) {
      final a = tickRot + i * tau / ticks;
      final long = i % 6 == 0;
      final r1 = r * 0.97;
      final r2 = r * (long ? 0.90 : 0.93);
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * r1,
        c + Offset(math.cos(a), math.sin(a)) * r2,
        tickPaint,
      );
    }

    // Sweep ring (rotating gradient arc)
    final sweepRect = Rect.fromCircle(center: c, radius: r * 0.76);
    canvas.drawArc(
      sweepRect,
      0,
      tau,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          transform: GradientRotation(t * tau * 2),
          colors: [
            AppColors.tealCyan.withValues(alpha: 0),
            AppColors.tealCyan.withValues(alpha: 0),
            AppColors.lavenderPurple,
            AppColors.tealCyan,
          ],
          stops: const [0.0, 0.55, 0.9, 1.0],
        ).createShader(sweepRect),
    );

    // Orbiting nodes
    final nodes = <Offset>[];
    final specs = [
      (radius: 0.97, speed: 1, phase: 0.0, size: 5.0),
      (radius: 0.76, speed: -2, phase: 2.1, size: 6.0),
      (radius: 0.55, speed: 3, phase: 4.2, size: 5.0),
      (radius: 0.76, speed: -2, phase: 5.3, size: 3.5),
    ];
    for (final s in specs) {
      final a = t * tau * s.speed + s.phase;
      nodes.add(c + Offset(math.cos(a), math.sin(a)) * (r * s.radius));
    }

    // Neural links between nodes
    final linkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.tealCyan.withValues(alpha: 0.35);
    for (var i = 0; i < nodes.length; i++) {
      for (var j = i + 1; j < nodes.length; j++) {
        canvas.drawLine(nodes[i], nodes[j], linkPaint);
      }
    }
    // Links to core
    for (final n in nodes) {
      canvas.drawLine(
        c,
        n,
        Paint()
          ..strokeWidth = 0.8
          ..color = AppColors.lavenderPurple.withValues(alpha: 0.2),
      );
    }

    // Node dots with glow
    for (var i = 0; i < nodes.length; i++) {
      canvas.drawCircle(
        nodes[i],
        specs[i].size * 2.6,
        Paint()
          ..color = AppColors.tealCyan.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawCircle(
        nodes[i],
        specs[i].size,
        Paint()
          ..color = isDark ? AppColors.textOnDark : AppColors.lavenderPurple,
      );
    }

    // Core
    final coreR = r * 0.30 * (1 + 0.05 * pulse);
    canvas.drawCircle(
      c,
      coreR * 1.9,
      Paint()
        ..color = AppColors.tealCyan.withValues(alpha: 0.45 + 0.2 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );
    canvas.drawCircle(
      c,
      coreR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: [
            AppColors.softLavender.withValues(alpha: isDark ? 0.95 : 1),
            AppColors.tealCyan,
            AppColors.deepIndigo,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: coreR)),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) =>
      old.t != t || old.isDark != isDark;
}

// ===========================================================================
// AURORA — slow drifting colour glows behind everything
// ===========================================================================
class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.t, required this.isDark});

  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final tau = math.pi * 2;
    final a = isDark ? 0.30 : 0.20;

    void blob(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: a), color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    blob(
      Offset(size.width * (0.25 + 0.12 * math.sin(t * tau)),
          size.height * (0.18 + 0.05 * math.cos(t * tau))),
      size.width * 0.75,
      AppColors.tealCyan,
    );
    blob(
      Offset(size.width * (0.85 + 0.10 * math.cos(t * tau)),
          size.height * (0.42 + 0.06 * math.sin(t * tau * 2))),
      size.width * 0.65,
      AppColors.lavenderPurple,
    );
    blob(
      Offset(size.width * (0.15 + 0.10 * math.sin(t * tau * 2)),
          size.height * (0.85 + 0.04 * math.cos(t * tau))),
      size.width * 0.7,
      AppColors.deepIndigo,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) =>
      old.t != t || old.isDark != isDark;
}

// ===========================================================================
// PARTICLES — tiny stars drifting upward and twinkling
// ===========================================================================
class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.t, required this.isDark});

  final double t;
  final bool isDark;

  static final List<_Particle> _particles = () {
    final rnd = math.Random(11);
    return List.generate(
      34,
      (_) => _Particle(
        x: rnd.nextDouble(),
        y: rnd.nextDouble(),
        r: 0.8 + rnd.nextDouble() * 1.6,
        rise: 1 + rnd.nextInt(2),
        twinkle: 1 + rnd.nextInt(3),
        phase: rnd.nextDouble() * math.pi * 2,
      ),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final base = isDark ? AppColors.tealCyan : AppColors.lavenderPurple;
    for (final p in _particles) {
      final y = ((p.y - t * p.rise) % 1.0 + 1.0) % 1.0;
      final tw = 0.5 + 0.5 * math.sin(t * math.pi * 2 * p.twinkle + p.phase);
      canvas.drawCircle(
        Offset(p.x * size.width, y * size.height),
        p.r,
        Paint()..color = base.withValues(alpha: (isDark ? 0.65 : 0.45) * tw),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) =>
      old.t != t || old.isDark != isDark;
}

class _Particle {
  const _Particle({
    required this.x,
    required this.y,
    required this.r,
    required this.rise,
    required this.twinkle,
    required this.phase,
  });

  final double x, y, r, phase;
  final int rise, twinkle;
}