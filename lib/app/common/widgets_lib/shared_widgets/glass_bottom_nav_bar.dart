import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';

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

/// Floating pill bottom nav — icon + label, sliding bottom indicator.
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

  static const double _horizontalMargin = 16;
  static const double _bottomMargin = 8;
  static const double _barHeight = 72;
  static const double _cornerRadius = 28;
  static const double _indicatorWidth = 30;
  static const double _indicatorHeight = 4;

  /// Bottom inset so scroll content clears the floating bar.
  static double reservedHeight(BuildContext context) {
    return _barHeight +
        _bottomMargin +
        MediaQuery.paddingOf(context).bottom;
  }

  /// Insets [child] so lists and buttons clear the floating bar + system nav.
  static Widget insetShellContent(BuildContext context, Widget child) {
    return Padding(
      padding: EdgeInsets.only(bottom: reservedHeight(context)),
      child: child,
    );
  }

  /// Overlays the floating bar on [child]. [child] must fill the stack so the
  /// area behind the pill shows page content — not an empty scaffold strip.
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
    final colors = _NavPalette.forBrightness(isDark);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        _horizontalMargin,
        0,
        _horizontalMargin,
        _bottomMargin + bottomInset,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_cornerRadius),
          boxShadow: [
            BoxShadow(
              color: colors.shadow,
              blurRadius: 14,
              offset: const Offset(0, 4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_cornerRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              height: _barHeight,
              decoration: BoxDecoration(
                color: colors.barBackground,
                borderRadius: BorderRadius.circular(_cornerRadius),
                border: Border.all(
                  color: colors.border,
                  width: 1,
                ),
              ),
              child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: currentIndex * itemWidth +
                          (itemWidth - _indicatorWidth) / 2,
                      bottom: 6,
                      child: Container(
                        width: _indicatorWidth,
                        height: _indicatorHeight,
                        decoration: BoxDecoration(
                          color: colors.active,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(items.length, (i) {
                        return Expanded(
                          child: _NavTile(
                            item: items[i],
                            selected: currentIndex == i,
                            colors: colors,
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
          ),
        ),
      ),
    );
  }
}

class _NavPalette {
  final Color barBackground;
  final Color border;
  final Color active;
  final Color inactive;
  final Color shadow;

  const _NavPalette({
    required this.barBackground,
    required this.border,
    required this.active,
    required this.inactive,
    required this.shadow,
  });

  factory _NavPalette.forBrightness(bool isDark) {
    if (isDark) {
      return _NavPalette(
        barBackground: const Color(0xFF1A2332).withValues(alpha: 0.72),
        border: AppColors.white.withValues(alpha: 0.08),
        active: AppColors.teal400,
        inactive: AppColors.grey400,
        shadow: AppColors.black.withValues(alpha: 0.25),
      );
    }

    return _NavPalette(
      barBackground: AppColors.white.withValues(alpha: 0.82),
      border: AppColors.black.withValues(alpha: 0.06),
      active: AppColors.teal600,
      inactive: AppColors.black3C4048,
      shadow: AppColors.black.withValues(alpha: 0.10),
    );
  }
}

class _NavTile extends StatelessWidget {
  final GlassBottomNavItem item;
  final bool selected;
  final _NavPalette colors;
  final VoidCallback onTap;

  const _NavTile({
    required this.item,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? colors.active : colors.inactive;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      splashColor: colors.active.withValues(alpha: 0.10),
      highlightColor: colors.active.withValues(alpha: 0.05),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.activeIcon : item.icon,
              size: 24,
              color: color,
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
