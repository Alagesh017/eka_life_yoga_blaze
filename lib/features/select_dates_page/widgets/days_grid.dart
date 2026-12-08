// lib/features/select_dates_page/widgets/days_grid.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/asset_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../modal/select_days_entity.dart';

class DaysGrid extends StatelessWidget {
  final List<SelectDaysEntity> items;
  final List<int> selectedDayIds;
  final void Function(int dayId) onToggle;

  final bool isDark;
  final ColorScheme cs;

  final double tileRadius;
  final double maxTileWidth;
  final double mainSpacing;
  final double crossSpacing;
  final double childAspectRatio;
  final double dayTextSize;

  final double sizeScale;

  static const Color kTeal600 = AppColors.teal600;
  static const Color kTeal700 = AppColors.teal700;

  const DaysGrid({
    super.key,
    required this.items,
    required this.selectedDayIds,
    required this.onToggle,
    required this.isDark,
    required this.cs,
    required this.tileRadius,
    required this.maxTileWidth,
    required this.mainSpacing,
    required this.crossSpacing,
    required this.childAspectRatio,
    required this.dayTextSize,
    this.sizeScale = 0.70,
  });

  @override
  Widget build(BuildContext context) {
    final double extent = (maxTileWidth * sizeScale).clamp(72.0, maxTileWidth);
    final double r = (tileRadius * sizeScale).clamp(6.0, tileRadius);
    final double ms = (mainSpacing * sizeScale).clamp(6.0, mainSpacing);
    final double csx = (crossSpacing * sizeScale).clamp(6.0, crossSpacing);
    final double txt = (dayTextSize * sizeScale).clamp(10.0, dayTextSize);
    final double aspect =
        sizeScale < 0.95 ? (childAspectRatio * 1.04) : childAspectRatio;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxW = constraints.maxWidth;

        int columns = ((maxW + csx) / (extent + csx)).floor();
        if (columns < 1) columns = 1;

        final double tileW = (maxW / columns) - (csx * (columns - 1) / columns);
        final double tileH = tileW / aspect;

        final int n = items.length;
        final int rows = (n / columns).ceil();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(rows, (row) {
            final int start = row * columns;
            final int end = (start + columns) > n ? n : (start + columns);
            final rowItems = items.sublist(start, end);

            return Padding(
              padding: EdgeInsets.only(bottom: row < rows - 1 ? ms : 8),
              child: SizedBox(
                height: tileH,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: rowItems.map((item) {
                  final int dayId = item.id;
                  final String dayShort = item.shortName;
                  final String dayLong = item.dayName;
                  final bool isSelected = selectedDayIds.contains(dayId);
                  final String? imagePath =
                      AssetPaths.weekdayImageForShortName(dayShort);

                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: dayLong,
                    hint: isSelected ? 'Selected' : 'Not selected',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onToggle(dayId);
                    },
                    child: Tooltip(
                      message: isSelected ? '$dayLong · selected' : dayLong,
                      child: AnimatedScale(
                        scale: isSelected ? 1.0 : 0.96,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: tileW,
                          height: tileH,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(r),
                            border: Border.all(
                              color: isSelected
                                  ? kTeal600
                                  : Colors.white.withValues(alpha: 0.18),
                              width: isSelected ? 2.0 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isSelected
                                    ? kTeal600.withValues(alpha: 0.40)
                                    : AppColors.black.withValues(alpha: 0.14),
                                blurRadius: isSelected ? 16 : 8,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            // inner radius = outer radius minus border width
                            borderRadius: BorderRadius.circular(r - 1),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // 1) Day image: sharp, NO blur
                                if (imagePath != null)
                                  Image.asset(
                                    imagePath,
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.medium,
                                    errorBuilder: (_, __, ___) =>
                                        const _FallbackBg(),
                                  )
                                else
                                  const _FallbackBg(),

                                // 2) Light overlay: image visible on top,
                                //    darker at the bottom for the text
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      stops: const [0.0, 0.45, 1.0],
                                      colors: isSelected
                                          ? [
                                              kTeal600.withValues(alpha: 0.10),
                                              kTeal700.withValues(alpha: 0.35),
                                              kTeal700.withValues(alpha: 0.85),
                                            ]
                                          : [
                                              AppColors.black
                                                  .withValues(alpha: 0.05),
                                              AppColors.black
                                                  .withValues(alpha: 0.25),
                                              AppColors.black.withValues(
                                                  alpha: isDark ? 0.82 : 0.75),
                                            ],
                                    ),
                                  ),
                                ),

                                // 3) Text at the bottom
                                Positioned(
                                  left: 6,
                                  right: 6,
                                  bottom: 8,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        dayShort,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                          fontSize: txt,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.3,
                                          height: 1.1,
                                          color: AppColors.white,
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x99000000),
                                              blurRadius: 6,
                                              offset: Offset(0, 1),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        dayLong,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                          fontSize:
                                              (txt * 0.42).clamp(8.0, 11.0),
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.4,
                                          color: AppColors.white
                                              .withValues(alpha: 0.88),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // 4) Check badge
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: AnimatedScale(
                                    scale: isSelected ? 1 : 0,
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutBack,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: const BoxDecoration(
                                        color: AppColors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: kTeal700,
                                      ),
                                    ),
                                  ),
                                ),

                                // 5) Ripple on top of everything
                                Material(
                                  color: AppColors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      onToggle(dayId);
                                    },
                                    overlayColor:
                                        WidgetStateProperty.resolveWith(
                                            (states) {
                                      if (states
                                          .contains(WidgetState.pressed)) {
                                        return AppColors.white
                                            .withValues(alpha: 0.12);
                                      }
                                      if (states
                                              .contains(WidgetState.hovered) ||
                                          states
                                              .contains(WidgetState.focused)) {
                                        return AppColors.white
                                            .withValues(alpha: 0.06);
                                      }
                                      return null;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                  }).toList(),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Shown when a day image is missing or the asset path is wrong,
/// so you notice it instead of seeing a blank tile.
class _FallbackBg extends StatelessWidget {
  const _FallbackBg();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.teal600, AppColors.deepTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}