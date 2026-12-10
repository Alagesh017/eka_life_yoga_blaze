import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';

class GlassBottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const GlassBottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Full-width bottom nav — bar fills the screen bottom; icons sit above home indicator.
class GlassBottomNavBar extends StatelessWidget {
  final List<GlassBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const GlassBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  /// Icon row height (excluding system home-indicator inset).
  static const double navRowHeight = 58;
  static const double _dashWidth = 28;
  static const double _dashHeight = 3;
  static const Duration _animDuration = Duration(milliseconds: 280);

  static double _homeIndicatorInset(BuildContext context) {
    return MediaQuery.viewPaddingOf(context).bottom;
  }

  /// Scroll/content inset: nav row + home indicator.
  static double reservedHeight(BuildContext context) {
    return navRowHeight + _homeIndicatorInset(context);
  }

  static Widget insetShellContent(BuildContext context, Widget child) {
    return Padding(
      padding: EdgeInsets.only(bottom: reservedHeight(context)),
      child: child,
    );
  }

  static Widget overlay({
    required BuildContext context,
    required List<GlassBottomNavItem> items,
    required int currentIndex,
    required ValueChanged<int> onTap,
    required Widget child,
  }) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: child),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassBottomNavBar(
            items: items,
            currentIndex: currentIndex,
            onTap: onTap,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _NavPalette.forBrightness(isDark);
    final bottomInset = _homeIndicatorInset(context);

    return Material(
      color: palette.barBackground,
      elevation: 8,
      shadowColor: AppColors.black.withValues(alpha: isDark ? 0.5 : 0.12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 1,
            color: palette.topDivider,
          ),
          SizedBox(
            height: navRowHeight,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedPositioned(
                      duration: _animDuration,
                      curve: Curves.easeOutCubic,
                      left: currentIndex * itemWidth +
                          (itemWidth - _dashWidth) / 2,
                      top: 0,
                      child: Container(
                        width: _dashWidth,
                        height: _dashHeight,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(_dashHeight),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(items.length, (i) {
                        return Expanded(
                          child: _NavTile(
                            item: items[i],
                            selected: currentIndex == i,
                            palette: palette,
                            onTap: () => onTap(i),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
          if (bottomInset > 0) SizedBox(height: bottomInset),
        ],
      ),
    );
  }
}

class _NavPalette {
  final Color barBackground;
  final Color topDivider;
  final Color accent;
  final Color activeIcon;
  final Color activeLabel;
  final Color inactiveIcon;

  const _NavPalette({
    required this.barBackground,
    required this.topDivider,
    required this.accent,
    required this.activeIcon,
    required this.activeLabel,
    required this.inactiveIcon,
  });

  factory _NavPalette.forBrightness(bool isDark) {
    const accent = AppColors.secondaryColor;

    if (isDark) {
      return _NavPalette(
        barBackground: const Color(0xFF171717),
        topDivider: AppColors.white.withValues(alpha: 0.06),
        accent: accent,
        activeIcon: accent,
        activeLabel: accent,
        inactiveIcon: AppColors.textOnDarkMuted,
      );
    }

    return _NavPalette(
      barBackground: AppColors.white,
      topDivider: AppColors.borderLight,
      accent: accent,
      activeIcon: accent,
      activeLabel: accent,
      inactiveIcon: AppColors.grey400,
    );
  }
}

class _NavTile extends StatelessWidget {
  final GlassBottomNavItem item;
  final bool selected;
  final _NavPalette palette;
  final VoidCallback onTap;

  const _NavTile({
    required this.item,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = selected ? palette.activeIcon : palette.inactiveIcon;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: selected ? 1.04 : 1.0,
                duration: GlassBottomNavBar._animDuration,
                curve: Curves.easeOutCubic,
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 23,
                  color: iconColor,
                ),
              ),
              AnimatedSize(
                duration: GlassBottomNavBar._animDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: palette.activeLabel,
                            height: 1.05,
                          ),
                        ),
                      )
                    : const SizedBox(width: 0, height: 0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}