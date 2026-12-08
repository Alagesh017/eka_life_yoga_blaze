import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

class HomeTodayYogaCarousel extends StatefulWidget {
  const HomeTodayYogaCarousel({
    super.key,
    required this.hasRoutine,
    this.onStartTodayYoga,
    this.onSelectRoutine,
  });

  final bool hasRoutine;
  final VoidCallback? onStartTodayYoga;
  final VoidCallback? onSelectRoutine;

  static const Map<int, String> dayAssets = {
    1: 'assets/mon.png',
    2: 'assets/tue.png',
    3: 'assets/wed.png',
    4: 'assets/thu.png',
    5: 'assets/fri.png',
    6: 'assets/sat.png',
    7: 'assets/sun.png',
  };

  static const Map<int, String> dayLabels = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  static const Map<int, String> dayQuotes = {
    1: 'Begin the week grounded—one steady breath at a time.',
    2: 'Strength grows quietly when you show up for yourself.',
    3: 'Find balance in movement and stillness.',
    4: 'Let gratitude flow through every pose.',
    5: 'Celebrate progress, not perfection.',
    6: 'Restore your body; soften your mind.',
    7: 'Rest deeply. You have earned this pause.',
  };

  @override
  State<HomeTodayYogaCarousel> createState() => _HomeTodayYogaCarouselState();
}

class _HomeTodayYogaCarouselState extends State<HomeTodayYogaCarousel> {
  static const int _dayCount = 7;
  late final PageController _pageController;
  late final int _todayIndex;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now().weekday;
    _todayIndex = today - 1;
    _index = _todayIndex;
    _pageController = PageController(
      initialPage: _todayIndex,
      viewportFraction: 0.92,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToToday() {
    if (_index == _todayIndex) return;
    _pageController.animateToPage(
      _todayIndex,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  VoidCallback? get _todayAction {
    if (widget.hasRoutine) return widget.onStartTodayYoga;
    return widget.onSelectRoutine ?? widget.onStartTodayYoga;
  }

  String get _todayButtonLabel =>
      widget.hasRoutine ? "Let's do today's yoga" : 'Select routine';

  @override
  Widget build(BuildContext context) {
    final cardHeight = MediaQuery.sizeOf(context).width * 0.58;
    final radius = BorderRadius.circular(20);
    final onTodayPage = _index == _todayIndex;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Your week',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: HomeScreenTheme.headingText(context),
                    ),
                  ),
                ),
                if (!onTodayPage)
                  TextButton.icon(
                    onPressed: _goToToday,
                    icon: const Icon(Icons.today_rounded, size: 18),
                    label: const Text('Back to today'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryColor,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: cardHeight.clamp(240.0, 360.0),
            child: PageView.builder(
              controller: _pageController,
              itemCount: _dayCount,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, page) {
                final iso = page + 1;
                final isToday = iso == DateTime.now().weekday;
                final asset = HomeTodayYogaCarousel.dayAssets[iso]!;
                final label = HomeTodayYogaCarousel.dayLabels[iso]!;
                final quote = HomeTodayYogaCarousel.dayQuotes[iso]!;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          asset,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: HomeScreenTheme.cardSurface(context),
                            child: const Icon(
                              Icons.self_improvement,
                              size: 48,
                              color: AppColors.primaryColor,
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.15),
                                Colors.black.withValues(
                                  alpha: isToday ? 0.5 : 0.72,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!isToday) ...[
                          Container(
                            color: Colors.black.withValues(alpha: 0.42),
                          ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 36,
                                    color: AppColors.white.withValues(alpha: 0.92),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'This day is blocked',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Practice unlocks on $label. For now, focus on today.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: AppColors.white.withValues(alpha: 0.88),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        Positioned(
                          left: 16,
                          right: 16,
                          top: 14,
                          child: Row(
                            children: [
                              if (isToday)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryColor,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Today',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.black,
                                    ),
                                  ),
                                ),
                              if (isToday) const SizedBox(width: 8),
                              Text(
                                label,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.white,
                                  shadows: const [
                                    Shadow(
                                      blurRadius: 8,
                                      color: Colors.black54,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          top: 56,
                          child: Text(
                            '“$quote”',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                              color: AppColors.white.withValues(alpha: 0.95),
                              shadows: const [
                                Shadow(
                                  blurRadius: 6,
                                  color: Colors.black45,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isToday)
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_todayAction != null)
                                  FilledButton(
                                    onPressed: _todayAction,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.white,
                                      foregroundColor: AppColors.deepIndigo,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      _todayButtonLabel,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                if (widget.hasRoutine) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Take a moment to arrive—then begin when you feel ready.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      height: 1.35,
                                      color: AppColors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_dayCount, (i) {
              final active = i == _index;
              final isTodayDot = i == _todayIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primaryColor
                      : isTodayDot
                          ? AppColors.primaryColor.withValues(alpha: 0.45)
                          : HomeScreenTheme.mutedText(context)
                              .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(6),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}