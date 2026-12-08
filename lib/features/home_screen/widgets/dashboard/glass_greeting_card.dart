import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/core/org/org_membership_prefs.dart';
import '../../../../app/navigation/routes/routes.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

class GlassGreetingCard extends StatefulWidget {
  const GlassGreetingCard({
    super.key,
    required this.name,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  final String name;
  final EdgeInsets margin;

  @override
  State<GlassGreetingCard> createState() => _GlassGreetingCardState();
}

class _GlassGreetingCardState extends State<GlassGreetingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    if (hour < 21) return 'Good Evening';
    return 'Good Night';
  }

  @override
  Widget build(BuildContext context) {
    final display =
        widget.name.trim().isEmpty ? 'Friend' : widget.name.trim();
    final greeting = _getGreeting();
    final isDark = HomeScreenTheme.isDark(context);
    final pal = _GreetingPalette(isDark);
    final orgName = OrgMembershipPrefs.organizationName;
    final showOrg = orgName != null &&
        (OrgMembershipPrefs.isOrgMember ||
            OrgMembershipPrefs.isOrgStaff ||
            OrgMembershipPrefs.usesOrgLeaderboard);

    final cardHeight = showOrg ? 128.0 : 118.0;
    final motion = _motion;
    final darkMotion = isDark ? motion : null;

    Widget cardBody = ClipRRect(
      borderRadius: BorderRadius.circular(isDark ? 20.5 : 22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: pal.cardGradient,
              ),
            ),
          ),
          if (isDark)
            Positioned.fill(
              child: CustomPaint(
                painter: _DarkInnerBorderPainter(),
              ),
            ),
          Positioned.fill(
            child: CustomPaint(
              painter: _GreetingBackdropPainter(
                isDark: isDark,
                motion: darkMotion,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                _AvatarBadge(
                  initial: display[0].toUpperCase(),
                  palette: pal,
                  pulse: darkMotion,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: pal.greetingAccent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        display,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: pal.nameText,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      if (showOrg) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.business_rounded,
                              size: 12,
                              color: pal.subtitleText,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                orgName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  color: pal.subtitleText,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 2),
                      Text(
                        'Let\'s practice today! 🧘',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: pal.subtitleText,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _LeaderboardChartNav(
                  isDark: isDark,
                  pulse: motion,
                  onTap: () => context.push(Routes.leaderboard),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isDark) {
      cardBody = AnimatedBuilder(
        animation: motion,
        builder: (context, child) {
          final t = motion.value;
          final glow = 0.22 + 0.14 * math.sin(t * math.pi * 2);
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2DD4BF).withValues(alpha: glow * 0.35),
                  blurRadius: 22,
                  spreadRadius: 0.5,
                ),
                BoxShadow(
                  color: pal.shadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    const Color(0xFFE8C547),
                    const Color(0xFF5EEAD4),
                    (math.sin(t * math.pi * 2) + 1) / 2,
                  )!
                      .withValues(alpha: 0.42 + glow * 0.2),
                  const Color(0xFF2DD4BF).withValues(alpha: 0.18 + glow * 0.12),
                  const Color(0xFFE8C547).withValues(alpha: 0.28),
                ],
              ),
            ),
            padding: const EdgeInsets.all(1.35),
            child: child,
          );
        },
        child: cardBody,
      );
    } else {
      cardBody = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: pal.shadow,
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: cardBody,
      );
    }

    return Padding(
      padding: widget.margin,
      child: RepaintBoundary(
        child: Material(
          color: AppColors.transparent,
          child: SizedBox(height: cardHeight, child: cardBody),
        ),
      ),
    );
  }
}

class _DarkInnerBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      const Radius.circular(19.5),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.white.withValues(alpha: 0.06);
    canvas.drawRRect(r, paint);
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          const Color(0xFF5EEAD4).withValues(alpha: 0.0),
          const Color(0xFF5EEAD4).withValues(alpha: 0.22),
          const Color(0xFFE8C547).withValues(alpha: 0.18),
          const Color(0xFF5EEAD4).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(r, accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GreetingPalette {
  _GreetingPalette(this.isDark);

  final bool isDark;

  List<Color> get cardGradient => isDark
      ? const [Color(0xFF0A1020), Color(0xFF060A14), Color(0xFF0B1224)]
      : const [Color(0xFFF7F4EE), Color(0xFFF3F0E8), Color(0xFFEDF7F3)];

  Color get shadow => isDark
      ? AppColors.black.withValues(alpha: 0.5)
      : AppColors.black.withValues(alpha: 0.08);

  Color get greetingAccent =>
      isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0D6B63);

  Color get nameText =>
      isDark ? AppColors.white : const Color(0xFF0B3D38);

  Color get subtitleText => isDark
      ? const Color(0xFF94A3B8)
      : const Color(0xFF4B6B66);

  Color get avatarRing =>
      isDark ? const Color(0xFF2DD4BF) : const Color(0xFF14B8A6);

  List<Color> get avatarFill => isDark
      ? const [Color(0xFF1A6B66), Color(0xFF0D4542)]
      : const [Color(0xFF2DD4BF), Color(0xFF0D9488)];
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge({
    required this.initial,
    required this.palette,
    this.pulse,
  });

  final String initial;
  final _GreetingPalette palette;
  final Animation<double>? pulse;

  @override
  Widget build(BuildContext context) {
    Widget ringGlow = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: palette.isDark
            ? [
                BoxShadow(
                  color: palette.avatarRing.withValues(alpha: 0.45),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Container(
        margin: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: palette.avatarRing, width: 2),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.avatarFill,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: GoogleFonts.poppins(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
    );

    if (palette.isDark && pulse != null) {
      ringGlow = AnimatedBuilder(
        animation: pulse!,
        builder: (context, child) {
          final s = 1 + 0.03 * math.sin(pulse!.value * math.pi * 2);
          return Transform.scale(scale: s, child: child);
        },
        child: ringGlow,
      );
    }

    return ringGlow;
  }
}

class _GreetingBackdropPainter extends CustomPainter {
  _GreetingBackdropPainter({required this.isDark, this.motion})
      : super(repaint: motion);

  final bool isDark;
  final Animation<double>? motion;

  @override
  void paint(Canvas canvas, Size size) {
    if (isDark) {
      final t = motion?.value ?? 0.0;
      const gold = Color(0xFFE8C547);
      for (var i = 0; i < 3; i++) {
        final r = size.height * (0.55 + i * 0.22);
        final pulse = 0.5 + 0.5 * math.sin((t + i * 0.2) * math.pi * 2);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = gold.withValues(alpha: 0.08 + pulse * 0.1 - i * 0.02);
        canvas.drawArc(
          Rect.fromCircle(
            center: Offset(size.width * 0.92, size.height * 0.42),
            radius: r + pulse * 2,
          ),
          2.4 + t * 0.08,
          1.2,
          false,
          paint,
        );
      }
      final tealStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.12);
      canvas.drawLine(
        Offset(0, size.height - 1),
        Offset(size.width * 0.62, size.height - 1),
        tealStroke,
      );
    } else {
      final mint = const Color(0xFFB8E6D5).withValues(alpha: 0.35);
      canvas.drawOval(
        Rect.fromLTWH(
          -size.width * 0.15,
          size.height * 0.55,
          size.width * 0.7,
          80,
        ),
        Paint()..color = mint,
      );
      canvas.drawOval(
        Rect.fromLTWH(size.width * 0.55, -30, size.width * 0.5, 70),
        Paint()..color = mint.withValues(alpha: 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GreetingBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.motion != motion;
}

/// Leaderboard entry — bar chart mock (dark + light).
class _LeaderboardChartNav extends StatelessWidget {
  const _LeaderboardChartNav({
    required this.isDark,
    required this.onTap,
    this.pulse,
  });

  final bool isDark;
  final VoidCallback onTap;
  final Animation<double>? pulse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Leaderboard',
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            width: 78,
            height: 88,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  right: 4,
                  top: 10,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? const Color(0xFF5EEAD4).withValues(alpha: 0.08)
                          : const Color(0xFF14B8A6).withValues(alpha: 0.1),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 14,
                  left: 8,
                  right: 8,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF5EEAD4).withValues(alpha: 0.5)
                          : const Color(0xFF94A3B8).withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 10,
                  right: 10,
                  child: _buildBars(),
                ),
                Positioned(
                  top: 6,
                  right: 10,
                  child: _buildTrophy(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrophy() {
    const icon = Icon(
      Icons.emoji_events_rounded,
      size: 18,
      color: Color(0xFFE8C547),
    );
    if (pulse == null) return icon;
    return AnimatedBuilder(
      animation: pulse!,
      builder: (context, child) {
        final s = 1 + 0.08 * math.sin(pulse!.value * math.pi * 2 + 0.5);
        return Transform.scale(scale: s, child: child);
      },
      child: icon,
    );
  }

  Widget _buildBars() {
    if (pulse == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: isDark
            ? [
                _bar(22, const Color(0xFF22D3EE)),
                _bar(34, const Color(0xFF2DD4BF)),
                _bar(
                  48,
                  null,
                  gradient: const [Color(0xFFFFB347), Color(0xFFFF8C42)],
                ),
              ]
            : [
                _bar(20, const Color(0xFF99F6E4)),
                _bar(42, const Color(0xFF2DD4BF)),
                _bar(28, const Color(0xFFD1D5DB)),
              ],
      );
    }

    return AnimatedBuilder(
      animation: pulse!,
      builder: (context, _) {
        final t = pulse!.value;
        double h(double base, double phase) =>
            base * (0.9 + 0.1 * math.sin((t + phase) * math.pi * 2));
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: isDark
              ? [
                  _bar(h(22, 0), const Color(0xFF22D3EE)),
                  _bar(h(34, 0.25), const Color(0xFF2DD4BF)),
                  _bar(
                    h(48, 0.5),
                    null,
                    gradient: const [
                      Color(0xFFFFB347),
                      Color(0xFFFF8C42),
                    ],
                  ),
                ]
              : [
                  _bar(h(20, 0), const Color(0xFF99F6E4)),
                  _bar(h(42, 0.25), const Color(0xFF2DD4BF)),
                  _bar(h(28, 0.5), const Color(0xFF6EE7B7)),
                ],
        );
      },
    );
  }

  Widget _bar(double h, Color? color, {List<Color>? gradient}) {
    return Container(
      width: 14,
      height: h,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        color: color,
        gradient: gradient != null
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: gradient,
              )
            : null,
      ),
    );
  }
}
