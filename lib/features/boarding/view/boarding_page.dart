import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/core/controllers/app_theme_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/buttons/eka_flow_cta_button.dart';
import '../controller/boarding_controller.dart';

/// Fixed chrome sizes so nothing shifts when the slide index changes.
const double _kThemeBlockHeight = 92;
const double _kCopyToChromeGap = 32;
const double _kCtaWidth = 156;

/// Onboarding keeps a dark photo overlay — text stays white even if the user
/// picks Light/Dark preference here (global theme must not affect this page).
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
    textTheme: base.apply(
      bodyColor: fg,
      displayColor: fg,
    ),
    primaryTextTheme: base.apply(
      bodyColor: fg,
      displayColor: fg,
    ),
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
          Obx(
            () => _OnboardingHeroImage(
              imageAsset: controller.activeSlide.imageAsset,
              transitionDuration: BoardingController.slideTransitionDuration,
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x1A000000),
                  Color(0x33000000),
                  Color(0xB3000000),
                  Color(0xE6000000),
                ],
                stops: [0.0, 0.45, 0.75, 1.0],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Obx(
                  () => _OnboardingCopyBlock(
                    title: controller.activeSlide.title,
                    subtitle: controller.activeSlide.subtitle,
                  ),
                ),
                const SizedBox(height: _kCopyToChromeGap),
                SizedBox(
                  height: _kThemeBlockHeight,
                  child: Obx(() {
                    if (!controller.isLastPage) {
                      return const SizedBox.shrink();
                    }
                    return const _ThemePreferenceRow();
                  }),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Obx(
                        () => _PageIndicators(
                          count: BoardingController.slides.length,
                          index: controller.currentPage.value,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Obx(
                      () => EkaFlowCtaButton(
                        label: 'Next',
                        width: _kCtaWidth,
                        foregroundColor: _kOnboardingText,
                        borderColor: AppColors.tealCyan,
                        onPressed: controller.isTransitioning.value
                            ? null
                            : controller.nextOrFinish,
                      ),
                    ),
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
}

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
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: Image.asset(
        imageAsset,
        key: ValueKey<String>(imageAsset),
        fit: BoxFit.cover,
        alignment: Alignment.center,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
      ),
    );
  }
}

class _OnboardingCopyBlock extends StatelessWidget {
  const _OnboardingCopyBlock({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  static const Duration _textFade = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 112),
      child: AnimatedSwitcher(
        duration: _textFade,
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
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: Column(
          key: ValueKey<String>('$title|$subtitle'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                color: _kOnboardingText,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                height: 1.15,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                color: _kOnboardingText.withValues(alpha: 0.72),
                fontSize: 16,
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageIndicators extends StatelessWidget {
  const _PageIndicators({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final active = i == index;
        return Container(
          margin: EdgeInsets.only(right: i < count - 1 ? 8 : 0),
          height: 4,
          width: active ? 28 : 18,
          decoration: BoxDecoration(
            color: active
                ? _kOnboardingText
                : _kOnboardingText.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class _ThemePreferenceRow extends StatelessWidget {
  const _ThemePreferenceRow();

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<AppThemeController>();

    return Obx(() {
      final selected = themeController.preference.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            'Appearance',
            style: GoogleFonts.poppins(
              color: _kOnboardingText,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ThemeChip(
                  label: 'Light',
                  icon: Icons.wb_sunny_outlined,
                  selected: selected == AppThemePreference.light,
                  onTap: () =>
                      themeController.setPreference(AppThemePreference.light),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ThemeChip(
                  label: 'Dark',
                  icon: Icons.nightlight_round,
                  selected: selected == AppThemePreference.dark,
                  onTap: () =>
                      themeController.setPreference(AppThemePreference.dark),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? AppColors.tealCyan
        : _kOnboardingText.withValues(alpha: 0.45);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: selected ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: _kOnboardingText, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: _kOnboardingText,
                    fontWeight: FontWeight.w600,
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