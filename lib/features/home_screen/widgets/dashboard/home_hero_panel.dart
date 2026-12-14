import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/core/navigation/app_drawer_opener.dart';
import '../../../../core/constants/asset_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';
import 'home_day_content.dart';
import 'home_yoga_live_tracking_card.dart';

enum HomeHeroLayer { full, backgroundOnly, foregroundOnly }

/// Top hero: day background image + time greeting (see product mock).
class HomeHeroPanel extends StatelessWidget {
  const HomeHeroPanel({
    super.key,
    required this.displayName,
    this.avatarAsset,
    this.loadingRoutine = false,
    this.hasRoutine = false,
    this.onStartTodayYoga,
    this.onSelectRoutine,
    this.layer = HomeHeroLayer.full,
  });

  final String displayName;
  final String? avatarAsset;
  final bool loadingRoutine;
  final bool hasRoutine;
  final VoidCallback? onStartTodayYoga;
  final VoidCallback? onSelectRoutine;
  final HomeHeroLayer layer;

  static const _tagline = 'A healthier you, a happier tomorrow';

  static String _titleCaseGreeting(int hour) {
    final phrase = HomeDayContent.timeGreetingPhrase(hour);
    return phrase
        .split(' ')
        .map((w) =>
            w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final todayIso = DateTime.now().weekday;
    final bgAsset = HomeDayContent.assetForWeekday(todayIso);
    final hour = DateTime.now().hour;
    final greeting = _titleCaseGreeting(hour);
    final name =
        displayName.trim().isEmpty ? 'Yogi' : displayName.trim();
    final size = MediaQuery.sizeOf(context);
    final scale = (size.width / 390).clamp(0.88, 1.12);
    final headlineSize = (21 * scale).clamp(18.0, 24.0);
    final taglineSize = (12.5 * scale).clamp(11.5, 14.0);
    final canvas = HomeScreenTheme.homeCanvas(context);

    final showBackground = layer != HomeHeroLayer.foregroundOnly;
    final showForeground = layer != HomeHeroLayer.backgroundOnly;
    final cardReserve =
        HomeYogaLiveTrackingCard.heroOverlapExtent + 4;
    // Keep in sync with [HomeDashboardContentAlign.horizontal].
    const hPad = 16.0;

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (showBackground) ...[
          Image.asset(
            bgAsset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) => ColoredBox(
              color: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFE8E8E8),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: isDark
                    ? [
                        const Color(0xFF0A0A0A).withValues(alpha: 0.96),
                        Colors.black.withValues(alpha: 0.84),
                        Colors.black.withValues(alpha: 0.58),
                        Colors.black.withValues(alpha: 0.22),
                        Colors.transparent,
                      ]
                    : [
                        const Color(0xFFEDF0F4).withValues(alpha: 0.95),
                        const Color(0xFFE2E6EC).withValues(alpha: 0.82),
                        const Color(0xFFD4D9E1).withValues(alpha: 0.52),
                        const Color(0xFFF2F4F7).withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                stops: const [0.0, 0.28, 0.52, 0.7, 0.88],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  canvas.withValues(alpha: 0),
                  canvas.withValues(alpha: 0.35),
                  canvas.withValues(alpha: 0.82),
                  canvas,
                ],
                stops: const [0.38, 0.62, 0.84, 1.0],
              ),
            ),
          ),
        ],
        if (showForeground)
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 4 * scale, hPad, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroHeaderRow(
                        avatarAsset: avatarAsset ?? 'assets/images/girl.png',
                        scale: scale,
                        isDark: isDark,
                      ),
                      SizedBox(height: (14 * scale).clamp(12.0, 18.0)),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: hPad),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroGreetingHeadline(
                            greeting: greeting,
                            name: name,
                            fontSize: headlineSize,
                            isDark: isDark,
                          ),
                          SizedBox(height: (3 * scale).clamp(2.0, 4.0)),
                          _HeroGreetingTagline(
                            text: _tagline,
                            fontSize: taglineSize,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: cardReserve),
              ],
            ),
          ),
      ],
    );
  }
}

class _HeroGreetingHeadline extends StatelessWidget {
  const _HeroGreetingHeadline({
    required this.greeting,
    required this.name,
    required this.fontSize,
    required this.isDark,
  });

  final String greeting;
  final String name;
  final double fontSize;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final base = GoogleFonts.poppins(
      fontSize: fontSize,
      height: 1.18,
      letterSpacing: -0.35,
    );

    const nameShadow = [
      Shadow(
        color: Color(0x66000000),
        blurRadius: 10,
        offset: Offset(0, 1),
      ),
    ];

    if (isDark) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$greeting, ',
              style: base.copyWith(
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
            TextSpan(
              text: name,
              style: base.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                shadows: nameShadow,
              ),
            ),
            TextSpan(
              text: '!',
              style: base.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.tealCyan,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    const nameOnPhotoShadow = [
      Shadow(
        color: Color(0x66000000),
        blurRadius: 10,
        offset: Offset(0, 1),
      ),
    ];

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$greeting, ',
            style: base.copyWith(
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0D0D0D),
            ),
          ),
          TextSpan(
            text: name,
            style: base.copyWith(
              fontWeight: FontWeight.w800,
              color: Colors.white,
              shadows: nameOnPhotoShadow,
            ),
          ),
          TextSpan(
            text: '!',
            style: base.copyWith(
              fontWeight: FontWeight.w800,
              color: Colors.white,
              shadows: nameOnPhotoShadow,
            ),
          ),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _HeroGreetingTagline extends StatelessWidget {
  const _HeroGreetingTagline({
    required this.text,
    required this.fontSize,
    required this.isDark,
  });

  final String text;
  final double fontSize;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final base = GoogleFonts.poppins(
      fontSize: fontSize,
      height: 1.35,
      letterSpacing: -0.1,
    );

    if (isDark) {
      return Text(
        text,
        style: base.copyWith(
          fontWeight: FontWeight.w400,
          color: Colors.white.withValues(alpha: 0.78),
        ),
      );
    }

    const split = 'A healthier you, ';
    final tail = text.startsWith(split) ? text.substring(split.length) : text;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: split,
            style: base.copyWith(
              fontWeight: FontWeight.w500,
              color: const Color(0xFF4A5D7A),
            ),
          ),
          TextSpan(
            text: tail,
            style: base.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepIndigo,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroHeaderRow extends StatelessWidget {
  const _HeroHeaderRow({
    required this.avatarAsset,
    required this.scale,
    required this.isDark,
  });

  final String avatarAsset;
  final double scale;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final logo = (42 * scale).clamp(38.0, 50.0);
    final brandBase = GoogleFonts.poppins(
      fontSize: (21 * scale).clamp(18.0, 24.0),
      fontWeight: FontWeight.w800,
      height: 1.05,
      letterSpacing: -0.3,
    );
    final avatarR = (20 * scale).clamp(18.0, 23.0);
    final menuSize = (40 * scale).clamp(36.0, 46.0);
    final titlePrimary =
        isDark ? Colors.white : const Color(0xFF0D0D0D);
    final yogaAccent =
        isDark ? AppColors.tealCyan : AppColors.deepIndigo;
    const chromeIconColor = Colors.white;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          AssetPaths.brandLogo,
          height: logo,
          width: logo,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.self_improvement,
            size: 38,
            color: titlePrimary.withValues(alpha: 0.92),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Eka Life ',
                  style: brandBase.copyWith(color: titlePrimary),
                ),
                TextSpan(
                  text: 'Yoga',
                  style: brandBase.copyWith(color: yogaAccent),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        _HeroGlossyChrome(
          onTap: () => AppDrawerOpener.open(context),
          width: avatarR * 2,
          height: avatarR * 2,
          borderRadius: BorderRadius.circular(avatarR),
          child: CircleAvatar(
            radius: avatarR - 2,
            backgroundImage: AssetImage(avatarAsset),
          ),
        ),
        SizedBox(width: 8 * scale),
        _HeroGlossyChrome(
          onTap: () => AppDrawerOpener.open(context),
          width: menuSize,
          height: menuSize,
          borderRadius: BorderRadius.circular(14),
          child: Icon(
            Icons.menu_rounded,
            color: chromeIconColor,
            size: (22 * scale).clamp(20.0, 26.0),
          ),
        ),
      ],
    );
  }
}

/// Frosted glass chip — profile avatar and menu (same look in light & dark hero).
class _HeroGlossyChrome extends StatelessWidget {
  const _HeroGlossyChrome({
    required this.child,
    required this.width,
    required this.height,
    required this.borderRadius,
    this.onTap,
  });

  final Widget child;
  final double width;
  final double height;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            splashColor: Colors.white.withValues(alpha: 0.12),
            highlightColor: Colors.white.withValues(alpha: 0.06),
            child: Ink(
              width: width,
              height: height,
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                color: Colors.white.withValues(alpha: 0.16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                  width: 1,
                ),
              ),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}