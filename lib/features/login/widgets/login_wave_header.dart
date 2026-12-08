import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/constants/asset_paths.dart';
import '../../../core/theme/app_colors.dart';
import 'login_wave_clipper.dart';

/// Top ~40% white panel: logo, brand, Sign In, animated theme border on wave edge.
class LoginWaveHeader extends StatefulWidget {
  const LoginWaveHeader({
    super.key,
    required this.height,
    required this.onSignUp,
  });

  final double height;
  final VoidCallback onSignUp;

  @override
  State<LoginWaveHeader> createState() => _LoginWaveHeaderState();
}

class _LoginWaveHeaderState extends State<LoginWaveHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _borderCtrl;

  @override
  void initState() {
    super.initState();
    _borderCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _borderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipPath(
            clipper: LoginWaveClipper(),
            child: const ColoredBox(color: AppColors.white),
          ),
          AnimatedBuilder(
            animation: _borderCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _LoginWaveBorderPainter(
                  progress: _borderCtrl.value,
                ),
                size: Size.infinite,
              );
            },
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topInset + 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      AssetPaths.brandLogo,
                      height: 36,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.spa,
                        color: AppColors.black,
                        size: 32,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: widget.onSignUp,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.black,
                      ),
                      icon: const Icon(Icons.person_outline),
                      label: Text(
                        'Sign Up',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  AppBrand.fullName,
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepIndigo,
                    height: 1.2,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                Center(
                  child: Text(
                    'Sign In',
                    style: GoogleFonts.poppins(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginWaveBorderPainter extends CustomPainter {
  _LoginWaveBorderPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = LoginWaveClipper.buildWavePath(size);
    final angle = progress * 2 * math.pi;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    final shader = SweepGradient(
      colors: const [
        AppColors.lavenderPurple,
        AppColors.tealCyan,
        AppColors.deepIndigo,
        AppColors.lavenderPurple,
      ],
      transform: GradientRotation(angle),
      center: Alignment.center,
    ).createShader(rect);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..shader = shader
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, border);

    // Extra highlight on the wave curve for a stronger “running” feel.
    final waveOnly = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = LinearGradient(
        colors: const [
          AppColors.tealCyan,
          AppColors.lavenderPurple,
          AppColors.tealCyan,
        ],
        begin: Alignment(-1 + 2 * progress, 0),
        end: Alignment(1 + 2 * progress, 0),
      ).createShader(rect);

    final wavePath = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.92,
        size.width * 0.55,
        size.height * 0.78,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.62,
        size.width,
        size.height * 0.85,
      );
    canvas.drawPath(wavePath, waveOnly);
  }

  @override
  bool shouldRepaint(covariant _LoginWaveBorderPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}