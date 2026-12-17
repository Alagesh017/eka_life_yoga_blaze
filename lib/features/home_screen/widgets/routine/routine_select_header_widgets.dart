// Shared helper functions and extracted widgets for RoutineSelectHeader
// This file contains public versions of helpers and sub-widgets
// formerly defined inside `routine_select_header.dart`.
// ignore_for_file: use_build_context_synchronously, use_super_parameters
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
export '../../service/user_service.dart';
import '../../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../../core/constants/asset_paths.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

Color autoOnColor(Color bg) {
  final b = ThemeData.estimateBrightnessForColor(bg);
  return b == Brightness.dark ? AppColors.white : AppColors.black;
}

Color mixWithTeal(Color base, {double opacity = 0.38}) {
  if (ThemeData.estimateBrightnessForColor(base) == Brightness.dark) {
    return base;
  }
  return Color.alphaBlend(
      AppColors.primaryColor.withValues(alpha: opacity), base);
}

Color shiftLightness(Color c, double delta) {
  final hsl = HSLColor.fromColor(c);
  final l = (hsl.lightness + delta).clamp(0.0, 1.0);
  return hsl.withLightness(l).toColor();
}

LinearGradient glassyGradient(Color base) {
  if (ThemeData.estimateBrightnessForColor(base) == Brightness.dark) {
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF000000), Color(0xFF141414)],
    );
  }
  final mixed = mixWithTeal(base, opacity: 0.38);
  final a = shiftLightness(mixed, 0.07).withValues(alpha: 0.78);
  final b = mixed.withValues(alpha: 0.78);
  final c = shiftLightness(mixed, -0.06).withValues(alpha: 0.78);
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [a, b, c],
    stops: const [0.0, 0.6, 1.0],
  );
}

class GlassyBar extends StatelessWidget {
  final Color baseColor;
  final BorderRadiusGeometry radius;
  final EdgeInsets padding;
  final Widget child;

  const GlassyBar({super.key, 
    required this.baseColor,
    required this.child,
    this.radius = const BorderRadius.vertical(top: Radius.circular(22)),
    this.padding = const EdgeInsets.fromLTRB(20, 18, 12, 12),
  });

  @override
  Widget build(BuildContext context) {
    final gradient = glassyGradient(baseColor);
    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: gradient),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(color: AppColors.white.withValues(alpha: 0.06)),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.20)),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

enum QuickPick { all, weekdays, weekend, invert, clear }

class DayOption {
  final int id;
  final String? shortName;
  final String? name;
  const DayOption({required this.id, this.shortName, this.name});
}

// Simple header title used by `RoutineSelectHeader`.
class HeaderTitle extends StatelessWidget {
  final Color textColor;
  final Color subTextColor;
  final String title;
  final String subtitle;

  const HeaderTitle({
    super.key,
    required this.textColor,
    required this.subTextColor,
    this.title = 'Routines',
    this.subtitle = 'Select a routine to begin',
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: tt.titleMedium
                ?.copyWith(color: textColor, fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(subtitle,
            style: tt.bodySmall?.copyWith(color: subTextColor, height: 1.0)),
      ],
    );
  }
}

/// Intro card for full-page Choose Routine (logo + title + subtitle).
class RoutineSelectIntroCard extends StatelessWidget {
  final Color textColor;
  final Color subTextColor;

  const RoutineSelectIntroCard({
    super.key,
    required this.textColor,
    required this.subTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF000000), Color(0xFF141414)]
              : [
                  AppColors.white,
                  AppColors.white.withValues(alpha: 0.96),
                ],
        ),
        border: Border.all(
          color: dark
              ? AppColors.white.withValues(alpha: 0.1)
              : AppColors.grey200,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: dark ? 0.28 : 0.06),
            blurRadius: dark ? 8 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: dark
                  ? AppColors.white.withValues(alpha: 0.08)
                  : HomeScreenTheme.accentSurface(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: dark
                    ? AppColors.white.withValues(alpha: 0.12)
                    : AppColors.grey200,
              ),
            ),
            child: Image.asset(
              AssetPaths.brandLogo,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.self_improvement_rounded,
                color: subTextColor,
                size: 28,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Routines',
                  style: GoogleFonts.poppins(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Select a routine to begin',
                  style: GoogleFonts.poppins(
                    color: subTextColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Simple difficulty chips widget (small, self-contained).
class DifficultyChips extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool premiumDark;

  const DifficultyChips({
    super.key,
    required this.value,
    required this.onChanged,
    this.premiumDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final choices = <String?>[null, 'Easy', 'Medium', 'Hard'];

    if (!premiumDark) {
      return Wrap(
        spacing: 8,
        children: choices.map((c) {
          final selected = c == value;
          final label = c ?? 'All';
          return ChoiceChip(
            label: Text(label, style: Theme.of(context).textTheme.labelLarge),
            selected: selected,
            onSelected: (_) => onChanged(c),
          );
        }).toList(),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      primary: false,
      child: Row(
        children: choices.map((c) {
          final selected = c == value;
          final label = c ?? 'All';
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: selected
                  ? const Color(0xFF7AD4E8).withValues(alpha: 0.92)
                  : const Color(0xFF0E1628).withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: () => onChanged(c),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: selected
                          ? Colors.transparent
                          : AppColors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.deepIndigo
                          : AppColors.white.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// Small badge summarizing allowed days.
class DaysBadge extends StatelessWidget {
  final List<int> allowedDays;
  final VoidCallback? onTap;

  const DaysBadge({Key? key, required this.allowedDays, this.onTap})
      : super(key: key);

  String _dayShortName(int id) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return (id >= 1 && id <= 7) ? names[id - 1] : '$id';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final count = allowedDays.length;
    final text = count == 7 ? 'Every day' : '$count days';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.calendar_today_rounded,
                  size: 16, color: cs.onPrimaryContainer),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                      letterSpacing: 0.3,
                    )),
                if (count < 7) ...[
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: allowedDays.map((day) {
                      return Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: cs.outline.withValues(alpha: 0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          _dayShortName(day),
                          style: tt.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                            color: cs.onSecondaryContainer,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(Icons.edit_rounded, size: 16, color: cs.primary),
            ],
          ],
        ),
      ),
    );
  }
}

class EditDaysSheetLite extends StatefulWidget {
  final List<DayOption> days;
  final Set<int> initialSelected;
  final Color headerColor;
  final bool compact;
  /// When set, user must select exactly this many weekdays (Ask AI / fixed-count routines).
  final int? exactSelectionCount;
  final String? headerTitle;
  final String? headerSubtitle;
  final String saveLabel;

  const EditDaysSheetLite({
    super.key,
    required this.days,
    required this.initialSelected,
    required this.headerColor,
    this.compact = false,
    this.exactSelectionCount,
    this.headerTitle,
    this.headerSubtitle,
    this.saveLabel = 'Save',
  });

  @override
  State<EditDaysSheetLite> createState() => _EditDaysSheetLiteState();
}

class _EditDaysSheetLiteState extends State<EditDaysSheetLite> {
  static const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  late Set<int> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initialSelected};
  }

  void _capToExactCount() {
    final n = widget.exactSelectionCount;
    if (n == null || _selected.length <= n) return;
    final sorted = _selected.toList()..sort();
    _selected = sorted.take(n).toSet();
  }

  void _applyQuick(QuickPick qp) {
    final days = widget.days;
    switch (qp) {
      case QuickPick.all:
        _selected = days.map((d) => d.id).toSet();
        break;
      case QuickPick.weekdays:
        _selected = days
            .where((d) => d.id >= 1 && d.id <= 5)
            .map((d) => d.id)
            .toSet();
        break;
      case QuickPick.weekend:
        _selected = days
            .where((d) => d.id == 6 || d.id == 7)
            .map((d) => d.id)
            .toSet();
        break;
      case QuickPick.invert:
        final all = days.map((d) => d.id).toSet();
        _selected = all.difference(_selected);
        break;
      case QuickPick.clear:
        _selected = {};
        break;
    }
    _capToExactCount();
    setState(() {});
  }

  void _toggleDay(int id, bool value) {
    setState(() {
      if (value) {
        final n = widget.exactSelectionCount;
        if (n != null && _selected.length >= n && !_selected.contains(id)) {
          return;
        }
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final exactSelectionCount = widget.exactSelectionCount;
    final headerColor = widget.headerColor;
    final onHeader = autoOnColor(mixWithTeal(headerColor));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sheetSurface = HomeScreenTheme.cardSurface(context);
    final sheetBorder = HomeScreenTheme.border(context);

    final titleStyle = compact
        ? tt.titleSmall?.copyWith(
            color: onHeader,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          )
        : tt.titleMedium?.copyWith(
            color: onHeader,
            fontWeight: FontWeight.w800,
          );
    final subtitleStyle = compact
        ? tt.bodySmall?.copyWith(
            color: onHeader.withValues(alpha: 0.88),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          )
        : tt.bodySmall?.copyWith(
            color: onHeader.withValues(alpha: 0.9),
            fontWeight: FontWeight.w600,
          );

    return Material(
      color: sheetSurface,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(compact ? 14 : 16),
      ),
      clipBehavior: Clip.antiAlias,
      child: FeatureSafeBody(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: compact ? 420 : 640),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header with icon, title and close
                ClipRRect(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(compact ? 14 : 16),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: compact
                          ? LinearGradient(
                              colors: HomeScreenTheme.isDark(context)
                                  ? const [
                                      Color(0xFF000000),
                                      Color(0xFF141414),
                                    ]
                                  : const [
                                      Color(0xFFFFFFFF),
                                      Color(0xFFF5F5F5),
                                    ],
                            )
                          : glassyGradient(headerColor),
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 12 : 16,
                        compact ? 10 : 14,
                        compact ? 4 : 12,
                        compact ? 10 : 14,
                      ),
                      child: Row(
                        children: [
                          if (!compact)
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.white.withValues(alpha: 0.94),
                                    AppColors.white.withValues(alpha: 0.72)
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.calendar_month_rounded,
                                color: mixWithTeal(headerColor)
                                    .withValues(alpha: 0.95),
                              ),
                            ),
                          if (!compact) const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.headerTitle ??
                                      (compact
                                          ? 'Workout days'
                                          : 'Edit day preference'),
                                  style: titleStyle,
                                ),
                                SizedBox(height: compact ? 2 : 4),
                                Text(
                                  widget.headerSubtitle ??
                                      (exactSelectionCount != null
                                          ? 'Pick exactly $exactSelectionCount day${exactSelectionCount == 1 ? '' : 's'} for this routine'
                                          : compact
                                              ? 'Tap days to toggle'
                                              : 'Choose the days you want to practice'),
                                  style: subtitleStyle,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: compact
                                ? VisualDensity.compact
                                : VisualDensity.standard,
                            iconSize: compact ? 20 : 24,
                            tooltip: 'Close',
                            icon: Icon(Icons.close_rounded, color: onHeader),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Content
                Container(
                  decoration: BoxDecoration(
                    color: sheetSurface,
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16)),
                    border: Border.all(color: sheetBorder),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 12 : 16,
                      compact ? 8 : 12,
                      compact ? 12 : 16,
                      compact ? 12 : 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Quick actions - centered and wrapped
                        Wrap(
                          spacing: compact ? 6 : 8,
                          runSpacing: compact ? 6 : 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final qp in {
                              QuickPick.all: 'All',
                              QuickPick.weekdays: 'Weekdays',
                              QuickPick.weekend: 'Weekend',
                              QuickPick.invert: 'Invert',
                              QuickPick.clear: 'Clear',
                            }.entries)
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 10 : 14,
                                    vertical: compact ? 6 : 10,
                                  ),
                                  minimumSize: Size(
                                    compact ? 0 : 64,
                                    compact ? 32 : 40,
                                  ),
                                  tapTargetSize: compact
                                      ? MaterialTapTargetSize.shrinkWrap
                                      : MaterialTapTargetSize.padded,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(compact ? 8 : 12),
                                  ),
                                  side: BorderSide(
                                    color: qp.key == QuickPick.clear
                                        ? cs.outlineVariant
                                            .withValues(alpha: 0.14)
                                        : cs.outlineVariant,
                                  ),
                                  foregroundColor: qp.key == QuickPick.clear
                                      ? cs.onSurfaceVariant
                                          .withValues(alpha: 0.92)
                                      : null,
                                  textStyle: compact
                                      ? tt.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        )
                                      : tt.labelLarge,
                                ),
                                onPressed: () => _applyQuick(qp.key),
                                child: Text(qp.value),
                              ),
                          ],
                        ),

                        SizedBox(height: compact ? 8 : 12),

                        Text(
                          exactSelectionCount != null
                              ? '${_selected.length} of $exactSelectionCount day${exactSelectionCount == 1 ? '' : 's'} selected'
                              : '${_selected.length} day${_selected.length == 1 ? '' : 's'} selected',
                          style: compact
                              ? tt.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: HomeScreenTheme.mutedText(context),
                                )
                              : tt.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: HomeScreenTheme.bodyText(context),
                                ),
                        ),

                        SizedBox(height: compact ? 8 : 12),

                        // Day chips (centered)
                        Wrap(
                          spacing: compact ? 6 : 8,
                          runSpacing: compact ? 6 : 8,
                          alignment: WrapAlignment.center,
                          children: List.generate(7, (i) {
                            final id = i + 1;
                            final on = _selected.contains(id);
                            return FilterChip(
                              label: Text(
                                _short[i],
                                style: (compact ? tt.labelSmall : tt.labelLarge)
                                    ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: compact ? 12 : null,
                                ),
                              ),
                              selected: on,
                              onSelected: (v) => _toggleDay(id, v),
                              showCheckmark: false,
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 4 : 8,
                                vertical: compact ? 0 : 4,
                              ),
                              visualDensity: VisualDensity.compact,
                              selectedColor: HomeScreenTheme.isDark(context)
                                  ? AppColors.white.withValues(alpha: 0.14)
                                  : AppColors.grey200,
                              backgroundColor:
                                  HomeScreenTheme.cardSurface(context),
                              side: BorderSide(
                                color: on
                                    ? HomeScreenTheme.bodyText(context)
                                        .withValues(alpha: 0.35)
                                    : sheetBorder,
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            );
                          }),
                        ),

                        SizedBox(height: compact ? 10 : 16),

                        // Action buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: compact ? 10 : 14,
                                  ),
                                  textStyle: compact
                                      ? tt.labelMedium
                                      : tt.titleSmall,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(compact ? 10 : 12),
                                  ),
                                  foregroundColor:
                                      cs.error.withValues(alpha: 0.98),
                                  side: BorderSide(
                                    color: cs.error.withValues(alpha: 0.82),
                                  ),
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Cancel'),
                              ),
                            ),
                            SizedBox(width: compact ? 8 : 12),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: compact ? 10 : 14,
                                  ),
                                  backgroundColor: compact
                                      ? const Color(0xFF7AD4E8)
                                      : AppColors.primaryButtonColor,
                                  foregroundColor: compact
                                      ? AppColors.deepIndigo
                                      : AppColors.white,
                                  disabledBackgroundColor:
                                      AppColors.primaryButtonColor
                                          .withValues(alpha: 0.45),
                                  disabledForegroundColor:
                                      AppColors.white.withValues(alpha: 0.72),
                                  textStyle: compact
                                      ? tt.labelMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        )
                                      : tt.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(compact ? 10 : 12),
                                  ),
                                ),
                                onPressed: exactSelectionCount == null ||
                                        _selected.length ==
                                            exactSelectionCount
                                    ? () {
                                        final sorted = _selected.toList()
                                          ..sort();
                                        Navigator.of(context).pop(sorted);
                                      }
                                    : null,
                                child: Text(widget.saveLabel),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

