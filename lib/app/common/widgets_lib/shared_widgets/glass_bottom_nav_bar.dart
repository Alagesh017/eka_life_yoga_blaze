import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';

class GlassBottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  /// Brand gradient icon (e.g. Ask AI tab) instead of single-color Material icon.
  final bool gradientIcon;

  const GlassBottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.gradientIcon = false,
  });
}

/// Floating pill bottom nav — glass blur, icons + labels (no top dash).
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
  static const double _bottomMargin = 10;
  static const double _barHeight = 72;
  static const double _cornerRadius = 28;
  static const Duration _animDuration = Duration(milliseconds: 280);

  /// Legacy name used by a few call sites.
  static const double navRowHeight = _barHeight;

  /// Bottom inset so scroll content clears the floating bar.
  static double reservedHeight(BuildContext context) {
    return _barHeight +
        _bottomMargin +
        MediaQuery.viewPaddingOf(context).bottom;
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
    final colors = _NavPalette.forBrightness(isDark);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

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
              blurRadius: 16,
              offset: const Offset(0, 6),
              spreadRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_cornerRadius),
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
            child: Row(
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
        barBackground: const Color(0xFF0D0D0D),
        border: AppColors.white.withValues(alpha: 0.08),
        active: AppColors.tealCyan,
        inactive: AppColors.white.withValues(alpha: 0.52),
        shadow: AppColors.black.withValues(alpha: 0.45),
      );
    }
    return _NavPalette(
      barBackground: const Color(0xFFF8FAFB),
      border: AppColors.black.withValues(alpha: 0.1),
      active: AppColors.tealCyan,
      inactive: AppColors.black.withValues(alpha: 0.42),
      shadow: AppColors.black.withValues(alpha: 0.14),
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: colors.active.withValues(alpha: 0.12),
        highlightColor: colors.active.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.06 : 1.0,
                duration: GlassBottomNavBar._animDuration,
                curve: Curves.easeOutCubic,
                child: item.gradientIcon
                    ? _GradientNavIcon(
                        icon: selected ? item.activeIcon : item.icon,
                        dimmed: !selected,
                      )
                    : Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 24,
                        color: color,
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: item.gradientIcon ? colors.active : color,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientNavIcon extends StatelessWidget {
  const _GradientNavIcon({
    required this.icon,
    this.dimmed = false,
  });

  final IconData icon;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dimmed ? 0.72 : 1,
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => const LinearGradient(
          colors: [
            AppColors.lavenderPurple,
            AppColors.tealCyan,
            AppColors.electricBlue,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
        child: Icon(icon, size: 24, color: AppColors.white),
      ),
    );
  }
}