// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../styles/themes/app_colors.dart';

/// Simple model for a pose + its accuracy percentage.
/// Wire this from your real data (e.g. aggregate `activities` by pose name
/// and average the accuracy field your API returns).
class PoseAccuracy {
  final String name;
  final double accuracy; // 0-100
  PoseAccuracy({required this.name, required this.accuracy});
}

/// Poster-style shareable post — cream background, bold two-tone
/// typography, a big circular accent shape, and clean flat icons.
/// Rendered off-screen at 1080x1350 (4:5 portrait) and captured to a
/// PNG for sharing.
class YogaShareCard extends StatelessWidget {
  final GlobalKey repaintKey;
  final String dateLabel;
  final String calories;
  final String sessions;
  final String duration;
  final List<PoseAccuracy> topPoses;
  final String userName;

  /// Kept for backward compatibility with existing callers — no
  /// longer used since the poster redesign dropped the mascot.
  final String? gender;

  const YogaShareCard({
    super.key,
    required this.repaintKey,
    required this.dateLabel,
    required this.calories,
    required this.sessions,
    required this.duration,
    required this.topPoses,
    this.userName = 'My',
    this.gender,
  });

  static const _cream = Color(0xFFF7F2EA);
  static const _ink = Color(0xFF1B2521);

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: repaintKey,
      child: Container(
        width: 1080,
        height: 1350,
        color: _cream,
        child: Stack(
          children: [
            // ---- Decorative circle accent (top-right, bleeding off edge) ----
            Positioned(
              top: -60,
              right: -140,
              child: Container(
                width: 620,
                height: 620,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.greenBright, AppColors.primaryColor],
                  ),
                ),
                child: Align(
                  alignment: Alignment.center,
                  child: Icon(Icons.self_improvement,
                      size: 260, color: _cream.withOpacity(0.9)),
                ),
              ),
            ),

            // ---- Vertical outline word along the left edge ----
            Positioned(
              left: 10,
              top: 90,
              bottom: 90,
              width: 90,
              child: Center(
                child: Transform.rotate(
                  angle: -1.5708, // -90°
                  child: Text(
                    'F L O W   •   F L O W   •   F L O W',
                    style: GoogleFonts.poppins(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 1.4
                        ..color = AppColors.primaryColor.withOpacity(0.18),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
            ),

            // ---- Main content ----
            Padding(
              padding: const EdgeInsets.fromLTRB(112, 56, 64, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hey, $userName',
                    style: GoogleFonts.dancingScript(
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),

                  // Big two-tone wordmark: "YO" solid, "GA" outline
                  // — bumped up for a stronger poster headline.
                  Stack(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'YO',
                            style: GoogleFonts.poppins(
                              fontSize: 180,
                              fontWeight: FontWeight.w800,
                              height: 0.9,
                              color: _ink,
                            ),
                          ),
                          Text(
                            'GA',
                            style: GoogleFonts.poppins(
                              fontSize: 180,
                              fontWeight: FontWeight.w800,
                              height: 0.9,
                              foreground: Paint()
                                ..style = PaintingStyle.stroke
                                ..strokeWidth = 3.6
                                ..color = AppColors.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      // White GA text clipped to the circular area
                      ClipPath(
                        clipper: _CircleClipper(),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const SizedBox(width: 180 * 2 * 0.9), // Approximate width of "YO"
                            Text(
                              'GA',
                              style: GoogleFonts.poppins(
                                fontSize: 180,
                                fontWeight: FontWeight.w800,
                                height: 0.9,
                                foreground: Paint()
                                  ..style = PaintingStyle.stroke
                                  ..strokeWidth = 3.6
                                  ..color = _cream,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 3,
                        color: AppColors.primaryColor,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'TODAY  ·  ${dateLabel.toUpperCase()}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: _ink.withOpacity(0.65),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 270),

                  // Stat row — flat poster-style icons, bigger numbers so
                  // calories / sessions / time read clearly at a glance.
                  Row(
                    children: [
                      _statBlock(Icons.local_fire_department_rounded,
                          calories, 'Calories'),
                      const SizedBox(width: 24),
                      _statBlock(
                          Icons.event_available_rounded, sessions, 'Sessions'),
                      const SizedBox(width: 24),
                      _statBlock(
                          Icons.hourglass_bottom_rounded, duration, 'Time'),
                    ],
                  ),

                  const SizedBox(height: 40),

                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 3,
                        color: AppColors.primaryColor,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'TOP 3 POSES',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: _ink.withOpacity(0.65),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  topPoses.isEmpty
                      ? Text(
                          'No yoga poses recorded yet',
                          style: GoogleFonts.poppins(
                              fontSize: 16, color: _ink.withOpacity(0.5)),
                        )
                      : Column(
                          children: List.generate(
                            topPoses.length.clamp(0, 3),
                            (i) => Padding(
                              padding: EdgeInsets.only(
                                  bottom: i == 2 ? 0 : 12),
                              child: _poseChip(topPoses[i], i + 1),
                            ),
                          ),
                        ),

                  const Spacer(),

                  // Footer: minimal logo mark (left) + social row (right).
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/app_logo.png',
                        height: 30,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Eka Life Yoga',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const Spacer(),
                      _socialDot(Icons.camera_alt_rounded),
                      const SizedBox(width: 10),
                      _socialDot(Icons.chat_bubble_rounded),
                      const SizedBox(width: 10),
                      _socialDot(Icons.ios_share_rounded),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBlock(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primaryColor, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              height: 1.0,
              color: _ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: _ink.withOpacity(0.55),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _poseChip(PoseAccuracy pose, int rank) {
    final pct = pose.accuracy.clamp(0, 100);
    final medalColors = {
      1: const Color(0xFFFFA53E),
      2: const Color(0xFFB9C0CC),
      3: const Color(0xFFB1652E),
    };

    final textSize = rank == 1 ? 24.0 : 20.0;
    final containerPadding = rank == 1 
        ? const EdgeInsets.symmetric(horizontal: 20, vertical: 20)
        : const EdgeInsets.symmetric(horizontal: 18, vertical: 16);
    final rankContainerSize = rank == 1 ? 44.0 : 36.0;
    final rankFontSize = rank == 1 ? 16.0 : 14.0;
    final percentageFontSize = rank == 1 ? 19.0 : 17.0;

    return Container(
      padding: containerPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: rankContainerSize,
            height: rankContainerSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (medalColors[rank] ?? AppColors.primaryColor)
                  .withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: Text(
              '#$rank',
              style: GoogleFonts.poppins(
                fontSize: rankFontSize,
                fontWeight: FontWeight.w800,
                color: medalColors[rank] ?? AppColors.primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              pose.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: textSize,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${pct.toStringAsFixed(0)}%',
              style: GoogleFonts.poppins(
                fontSize: percentageFontSize,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _socialDot(IconData icon) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _ink.withOpacity(0.06),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 16, color: _ink.withOpacity(0.7)),
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    // This matches the decorative circle's position and size
    final circleX = size.width - (620 / 2) + 140;
    const circleY = -60 + 620 / 2;
    path.addOval(Rect.fromCircle(
      center: Offset(circleX, circleY),
      radius: 620 / 2,
    ));
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}