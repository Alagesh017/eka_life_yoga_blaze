// ignore_for_file: deprecated_member_use, unused_element, non_constant_identifier_names, use_build_context_synchronously
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../model/yoga_pose.dart';
import '../../model/yoga_routine.dart';
import '../../view/routine_select_preview_page.dart';
import '../choose_routine/choose_routine_premium_card.dart';
import 'routine_select_shared.dart';

const List<Color> _proSeeds = <Color>[
  AppColors.teal500,
  AppColors.teal600,
  AppColors.teal700,
  AppColors.teal800,
  AppColors.darkTeal,
  AppColors.primaryColor,
  AppColors.secondaryColor,
  AppColors.tealMid,
];

int _stableSeedIndex(Object a, Object b, int modulo) {
  final seed = (a.hashCode ^ (b.hashCode * 31)) & 0x7fffffff;
  return seed % modulo;
}

Color _shiftHue(Color c, double delta) {
  final h = HSLColor.fromColor(c);
  final hue = (h.hue + delta) % 360;
  return h.withHue(hue < 0 ? hue + 360 : hue).toColor();
}

Color _tuneHsl(Color c, {double ds = 0.0, double dl = 0.0}) {
  final h = HSLColor.fromColor(c);
  final s = (h.saturation + ds).clamp(0.0, 1.0);
  final l = (h.lightness + dl).clamp(0.0, 1.0);
  return h.withSaturation(s).withLightness(l).toColor();
}

Color _pastelFrom(Color base, {double lightness = 0.93}) {
  final h = HSLColor.fromColor(base);
  return h.withLightness(lightness.clamp(0.86, 0.96)).toColor();
}

List<Color> _previewGradientColors(Color accent) {
  final c1 = _tuneHsl(accent, ds: 0.28, dl: -0.02);
  final c2 = _tuneHsl(_shiftHue(accent, 18), ds: 0.22, dl: 0.04);
  return [c1, c2];
}

List<Color> _selectGradientColors(Color accent) {
  final c1 = _tuneHsl(accent, ds: 0.32, dl: -0.04);
  final c2 = _tuneHsl(_shiftHue(accent, -16), ds: 0.26, dl: 0.02);
  return [c1, c2];
}

List<Color> _multicolorSelectBorderColors(Color accent) {
  return [
    AppColors.grey300,
    AppColors.grey400,
    AppColors.grey300,
    AppColors.grey400,
  ];
}

Widget _gradientBorderSelectButton({
  required BuildContext context,
  required bool enabled,
  required bool isSelected,
  required bool isSaving,
  required VoidCallback? onPressed,
  required List<Color> borderColors,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final innerBg = isDark
      ? const Color(0xFF141414)
      : AppColors.white;
  final border = isSelected
      ? [
          AppColors.grey.withValues(alpha: isDark ? 0.85 : 1),
          AppColors.grey400.withValues(alpha: isDark ? 0.65 : 0.85),
          AppColors.grey.withValues(alpha: isDark ? 0.85 : 1),
        ]
      : borderColors;
  final labelColor = isSelected
      ? (isDark ? AppColors.white.withValues(alpha: 0.78) : AppColors.grey600)
      : (isDark ? const Color(0xFFB8E8F4) : AppColors.deepIndigo);
  final label = isSaving
      ? 'Saving...'
      : (isSelected ? 'Selected' : 'Select');

  return SizedBox(
    width: double.infinity,
    height: 40,
    child: Opacity(
      opacity: (enabled || isSaving) ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: border,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(1.5),
          child: Material(
            color: innerBg,
            borderRadius: BorderRadius.circular(10.5),
            child: InkWell(
              onTap: (enabled && !isSaving) ? onPressed : null,
              borderRadius: BorderRadius.circular(10.5),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSaving)
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: labelColor,
                        ),
                      )
                    else
                      Icon(
                        isSelected ? Icons.check_circle_outline : Icons.check,
                        size: 17,
                        color: labelColor,
                      ),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      style: TextStyle(
                        color: labelColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _BrightGradientButton({
  required bool enabled,
  required List<Color> colors,
  required String label,
  IconData? icon,
  Widget? leading,
  required VoidCallback? onPressed,
  double height = 40,
  BorderRadiusGeometry radius = const BorderRadius.all(Radius.circular(12)),
  EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12),
  double shadowOpacity = 0.32,
}) {
  final gradient = enabled ? colors : [AppColors.grey400, AppColors.grey600];
  return DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight),
      borderRadius: radius,
      boxShadow: [
        BoxShadow(
          color: (enabled ? colors.last : AppColors.black)
              .withValues(alpha: enabled ? shadowOpacity : 0.12),
          blurRadius: enabled ? 16 : 8,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.transparent,
          shadowColor: AppColors.transparent,
          padding: padding,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) leading,
            if (leading != null) const SizedBox(width: 8),
            if (icon != null && leading == null)
              Icon(icon, color: AppColors.white, size: 18),
            if (icon != null && leading == null) const SizedBox(width: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.white, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Small, elegant lock badge shown top-left on a locked/unavailable routine
/// card. No blur, no grey/blue wash — the card keeps its normal colors.
/// Purely a visual signal; the Select button handles navigating to upgrade.
Widget _LockBadge(Color accent) {
  return IgnorePointer(
    child: Positioned(
      top: 10,
      left: 10,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [accent, _tuneHsl(accent, dl: -0.08)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.white, width: 1.6),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.lock_rounded, color: AppColors.white, size: 16),
      ),
    ),
  );
}

class RoutineSelectGridTab extends StatelessWidget {
  final List<YogaRoutine> routines;
  final Map<int, YogaPose> poseMap;
  final void Function(YogaRoutine) onSelectPressed;
  final int? savingId;
  final bool saving;
  final List<int> allowedDays;
  final int? selectedRoutineId;
  final bool compactListLayout;
  final bool showCustomManageActions;
  final void Function(YogaRoutine)? onEditRoutine;
  final void Function(YogaRoutine)? onDeleteRoutine;
  /// When true, grid/list sizes to children (e.g. inside parent [ListView]).
  final bool shrinkWrap;
  /// Routine picker shows replace confirm; Ask AI apply flow handles its own.
  final bool confirmBeforeSelect;

  const RoutineSelectGridTab({
    super.key,
    required this.routines,
    required this.poseMap,
    required this.onSelectPressed,
    required this.savingId,
    required this.saving,
    required this.allowedDays,
    this.selectedRoutineId,
    this.compactListLayout = false,
    this.showCustomManageActions = false,
    this.onEditRoutine,
    this.onDeleteRoutine,
    this.shrinkWrap = false,
    this.confirmBeforeSelect = true,
  });

  Widget _customManageIcons(BuildContext context, YogaRoutine r) {
    if (!showCustomManageActions) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit routine',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          onPressed: onEditRoutine == null
              ? null
              : () {
                  Feedback.forTap(context);
                  onEditRoutine!(r);
                },
          icon: Icon(Icons.edit_outlined, size: 19, color: cs.primary),
        ),
        IconButton(
          tooltip: 'Delete routine',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          onPressed: onDeleteRoutine == null
              ? null
              : () {
                  Feedback.forTap(context);
                  onDeleteRoutine!(r);
                },
          icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.red600),
        ),
      ],
    );
  }

  Gradient _softGradient(BuildContext context, Color pastel, Color accent) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final endLightness = isDark ? 0.18 : 0.94;
    final startLightness = isDark ? 0.14 : null;
    final end =
        HSLColor.fromColor(accent).withLightness(endLightness).toColor();
    final start = startLightness != null
        ? HSLColor.fromColor(pastel).withLightness(startLightness).toColor()
        : pastel;
    return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, end]);
  }

  Widget _watermarkTopRight(Color tint) {
    return Positioned(
      top: 40,
      right: 8,
      child: Icon(Icons.self_improvement_rounded,
          size: 64, color: tint.withValues(alpha: 0.16)),
    );
  }

  Widget _selectedRibbon(Color accent) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lineWidth = constraints.maxWidth * 1.5;
        return IgnorePointer(
          ignoring: true,
          child: Center(
            child: Transform.rotate(
              angle: -math.pi / 3.5,
              child: Container(
                width: lineWidth,
                height: 32,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    accent.withValues(alpha: 0.55),
                    accent.withValues(alpha: 0.40)
                  ]),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.black.withValues(alpha: 0.06),
                        blurRadius: 6)
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('SELECTED',
                    style: TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _typeBadge(BuildContext context, String label) {
    final cs = Theme.of(context).colorScheme;
    final isCustom = label.toLowerCase() == 'custom';
    final bg = isCustom ? cs.secondaryContainer : cs.surfaceContainerHighest;
    final fg = isCustom ? cs.onSecondaryContainer : cs.onSurfaceVariant;
    final icon = isCustom ? Icons.auto_awesome_rounded : Icons.layers_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: cs.outlineVariant)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: fg),
        const SizedBox(width: 6),
        Text(label,
            style:
                TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12))
      ]),
    );
  }

  int _totalDays(YogaRoutine r) {
    final keys = (r.metadata ?? const <String, dynamic>{})
        .keys
        .map((k) => dayNumber(k))
        .where((n) => n > 0)
        .toSet()
        .toList()
      ..sort();
    return keys.length;
  }

  int _schemeIndex(YogaRoutine r, int index) =>
      _stableSeedIndex(r.id, r.name, _proSeeds.length);
  Color _accentForCard(YogaRoutine r, int index) =>
      _proSeeds[_schemeIndex(r, index)];
  Color _borderForCard(YogaRoutine r, int index) =>
      _tuneHsl(_accentForCard(r, index), ds: -0.12, dl: -0.06);
  Color _pastelFill(BuildContext context, Color base) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _pastelFrom(base, lightness: isDark ? 0.22 : 0.93);
  }

  String _typeLabel(YogaRoutine r) {
    final raw = (r.activityType ?? '').toString().trim();
    if (raw.isEmpty) return 'Basic';
    return raw.toLowerCase().contains('custom') ? 'Custom' : 'Basic';
  }

  Color _difficultyColor(String difficulty) {
    final lower = difficulty.toLowerCase();
    if (lower.contains('beginner') || lower.contains('easy')) {
      return AppColors.teal500;
    } else if (lower.contains('intermediate') || lower.contains('medium')) {
      return AppColors.teal700;
    } else if (lower.contains('advanced') || lower.contains('hard')) {
      return AppColors.red600;
    }
    return AppColors.teal600;
  }

  Future<int?> _getPersistedSelectedId() async {
    final id = Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id');
    return id;
  }

  Future<bool> _confirmSelectPopup(BuildContext context,
      {required YogaRoutine r, required Color accent}) async {
    final cs = Theme.of(context).colorScheme;
    final isCustom = _typeLabel(r).toLowerCase() == 'custom';
    final existingSelected =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selectedRoutineId') ??
            Globals.sharedPreferences.getInt('selected_routine_id');
    final hasSelected = (existingSelected ?? 0) > 0;

    return (await showGeneralDialog<bool>(
          context: context,
          barrierDismissible: true,
          barrierLabel: 'Close',
          barrierColor: AppColors.black.withValues(alpha: 0.0),
          transitionDuration: Duration.zero,
          pageBuilder: (ctx, a1, a2) => const SizedBox.shrink(),
          transitionBuilder: (ctx, animation, secondary, child) {
            final blurT = CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.35, curve: Curves.easeOut));
            final cardFadeT = CurvedAnimation(
                parent: animation,
                curve: const Interval(0.15, 1.0, curve: Curves.easeOutCubic));
            final cardScaleT = CurvedAnimation(
                parent: animation,
                curve: const Interval(0.25, 1.0, curve: Curves.elasticOut));

            final baseSurface = cs.surface;
            final cardBg =
                Color.alphaBlend(accent.withValues(alpha: 0.04), baseSurface);

            return Stack(
              children: [
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                        sigmaX: 8 * blurT.value, sigmaY: 8 * blurT.value),
                    child: Container(
                        color: AppColors.black
                            .withValues(alpha: 0.08 * blurT.value)),
                  ),
                ),
                Center(
                  child: FadeTransition(
                    opacity: cardFadeT,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.92, end: 1.0)
                          .animate(cardScaleT),
                      child: _AnimatedNeonCard(
                        accent: accent.withValues(alpha: 0.75),
                        shadowColor: accent.withValues(alpha: 0.18),
                        borderOpacity: 0.18,
                        background: cardBg,
                        child: _PopupBody(
                          routineName: r.name,
                          subtitleAlt: _typeLabel(r),
                          isCustom: isCustom,
                          hasSelected: hasSelected,
                          accent: accent,
                          colors: cs,
                          onCancel: () => Navigator.of(ctx).pop(false),
                          onConfirm: () => Navigator.of(ctx).pop(true),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        )) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int?>(
      future: selectedRoutineId != null
          ? Future.value(selectedRoutineId)
          : _getPersistedSelectedId(),
      builder: (context, snap) {
        final effectiveSelectedId = snap.data;
        final cs = Theme.of(context).colorScheme;
        final textScale =
            MediaQuery.of(context).textScaleFactor.clamp(1.0, 1.15);

        if (compactListLayout) {
          return ListView.separated(
            primary: false,
            shrinkWrap: shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            physics: shrinkWrap
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            itemCount: routines.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final r = routines[index];
              final accent = _accentForCard(r, index);
              final isSavingThis = saving && savingId == r.id;
              final isSelected = (effectiveSelectedId != null) &&
                  (r.id == effectiveSelectedId);
              final disabled = isSavingThis || isSelected;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChooseRoutinePremiumCard(
                    animationIndex: index,
                    routine: r,
                    totalDays: countRoutineDaysForCard(r),
                    participantCount: countUniquePosesForCard(r),
                    isSelected: isSelected,
                    isSaving: isSavingThis,
                    selectEnabled: !disabled,
                    headerTrailing: _customManageIcons(context, r),
                    onOpenPreview: () => RoutineSelectPreviewPage.open(
                      context,
                      routine: r,
                      poseMap: poseMap,
                      allowedDays: allowedDays,
                      isSelected: isSelected,
                      isSaving: isSavingThis,
                      onSelect: () => onSelectPressed(r),
                    ),
                    onSelect: () async {
                      Feedback.forTap(context);
                      if (confirmBeforeSelect) {
                        final ok = await _confirmSelectPopup(
                          context,
                          r: r,
                          accent: accent,
                        );
                        if (ok) onSelectPressed(r);
                      } else {
                        onSelectPressed(r);
                      }
                    },
                  ),
                ],
              );
            },
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final int cross = width >= 1120
                ? 3
                : width >= 720
                    ? 2
                    : 1;

            const spacing = 14.0;
            final tileWidth = (width - (cross - 1) * spacing) / cross;

            double desiredHeight;
            if (cross == 1) {
              desiredHeight = 200;
            } else if (cross == 2) {
              desiredHeight = 185;
            } else {
              desiredHeight = 160;
            }
            desiredHeight += (textScale - 1.0) * 16.0;

            final aspect = (tileWidth / desiredHeight).clamp(0.95, 2.0);

            return GridView.builder(
              primary: false,
              shrinkWrap: shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              itemCount: routines.length,
              physics: shrinkWrap
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cross,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: aspect,
              ),
              itemBuilder: (context, index) {
                final r = routines[index];
                final accent = _accentForCard(r, index);
                final borderColor = _borderForCard(r, index);
                final pastel = _pastelFill(context, borderColor);
                final grd = _softGradient(context, pastel, accent);

                final isSavingThis = saving && savingId == r.id;
                final isSelected = (effectiveSelectedId != null) &&
                    (r.id == effectiveSelectedId);
                final disabled = isSavingThis || isSelected;
                final isDark =
                    Theme.of(context).brightness == Brightness.dark;

                return _HoverScale(
                  child: Card(
                    margin: EdgeInsets.zero,
                    elevation: isDark ? 0.5 : 1.5,
                    color: cs.surface,
                    shadowColor: AppColors.black.withValues(alpha: 0.06),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: cs.outlineVariant)),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Container(decoration: BoxDecoration(gradient: grd)),
                        if (isDark)
                          Positioned.fill(
                            child: ColoredBox(
                              color: cs.surface.withValues(alpha: 0.72),
                            ),
                          ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  accent.withValues(
                                      alpha: isDark ? 0.10 : 0.04),
                                  accent.withValues(
                                      alpha: isDark ? 0.05 : 0.02)
                                ]),
                          ),
                        ),
                        _watermarkTopRight(borderColor),
                        AnimatedOpacity(
                          opacity: isSelected ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                  child: Container(
                                      color: AppColors.black
                                          .withValues(alpha: 0.04))),
                              Positioned.fill(child: _selectedRibbon(accent)),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Material(
                                  color: AppColors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      Feedback.forTap(context);
                                      RoutineSelectPreviewPage.open(
                                        context,
                                        routine: r,
                                        poseMap: poseMap,
                                        allowedDays: allowedDays,
                                        isSelected: isSelected,
                                        isSaving: isSavingThis,
                                        onSelect: () => onSelectPressed(r),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            _typeBadge(context, _typeLabel(r)),
                                            const Spacer(),
                                            _customManageIcons(context, r),
                                            dayBadge(
                                              context,
                                              _totalDays(r),
                                              accent,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          r.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          softWrap: true,
                                          style: TextStyle(
                                            color: cs.onSurface,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                            height: 1.22,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Tooltip(
                                              message:
                                                  'Activity: ${r.activityType ?? "Yoga"}',
                                              child: chip(
                                                context,
                                                Icons.fitness_center_rounded,
                                                r.activityType ?? 'Yoga',
                                              ),
                                            ),
                                            Tooltip(
                                              message:
                                                  'Category: ${r.routineType}',
                                              child: chip(
                                                context,
                                                Icons.category_rounded,
                                                r.routineType,
                                              ),
                                            ),
                                            Tooltip(
                                              message:
                                                  'Difficulty: ${r.difficulty}',
                                              child: statChip(
                                                context,
                                                Icons.flag_rounded,
                                                r.difficulty,
                                                _difficultyColor(r.difficulty),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _gradientBorderSelectButton(
                                context: context,
                                enabled: !disabled,
                                isSelected: isSelected,
                                isSaving: isSavingThis,
                                borderColors:
                                    _multicolorSelectBorderColors(accent),
                                onPressed: () async {
                                  Feedback.forTap(context);
                                  if (confirmBeforeSelect) {
                                    final ok = await _confirmSelectPopup(
                                      context,
                                      r: r,
                                      accent: accent,
                                    );
                                    if (ok) onSelectPressed(r);
                                  } else {
                                    onSelectPressed(r);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        // Locked routines: no blur, no grey wash — just a
                        // small lock badge top-left. The Select button
                        // routes to the subscription page instead of the
                        // normal select flow.
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _AnimatedNeonCard extends StatelessWidget {
  final Color accent;
  final Color shadowColor;
  final double borderOpacity;
  final Color? background;
  final Widget child;
  const _AnimatedNeonCard(
      {required this.accent,
      required this.shadowColor,
      required this.borderOpacity,
      this.background,
      required this.child});

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: CustomPaint(
        painter: _NeonBorderPainter(
          progress: 0.35,
          color: accent.withValues(alpha: borderOpacity),
          radius: 18,
          stroke: 1.4,
        ),
        child: Material(
          color: AppColors.transparent,
          surfaceTintColor: AppColors.transparent,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: background ??
                  Color.alphaBlend(accent.withValues(alpha: 0.03), surface),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _PopupBody extends StatelessWidget {
  final String routineName;
  final String subtitleAlt;
  final bool isCustom;
  final bool hasSelected;
  final Color accent;
  final ColorScheme colors;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  const _PopupBody({
    required this.routineName,
    required this.subtitleAlt,
    required this.isCustom,
    required this.hasSelected,
    required this.accent,
    required this.colors,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final cs = colors;
    final icon = isCustom ? Icons.auto_awesome_rounded : Icons.layers_rounded;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.97, end: 1.03),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: accent.withValues(alpha: 0.12),
                  child: Icon(icon, color: accent, size: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Confirm this routine?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: cs.onSurface,
                            fontWeight: FontWeight.w900,
                            fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      routineName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                  onTap: onCancel,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(Icons.close_rounded,
                          color: cs.onSurfaceVariant))),
            ],
          ),
          const SizedBox(height: 12),
          if (hasSelected)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.deepOrange.withValues(alpha: 0.45))),
              child: Text(
                'This will replace your current selection.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: cs.error,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          if (hasSelected) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      side: BorderSide(color: cs.outline),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10))),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BrightGradientButton(
                  enabled: true,
                  colors: _selectGradientColors(accent),
                  icon: Icons.check_rounded,
                  label: 'Confirm',
                  onPressed: onConfirm,
                  height: 42,
                  radius: const BorderRadius.all(Radius.circular(10)),
                  shadowOpacity: 0.30,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NeonBorderPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double radius;
  final double stroke;
  _NeonBorderPainter(
      {required this.progress,
      required this.color,
      required this.radius,
      this.stroke = 1.4});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect.deflate(stroke), Radius.circular(radius));
    final shader = SweepGradient(
      startAngle: 0,
      endAngle: math.pi * 2,
      colors: [
        color.withValues(alpha: 0.06),
        color.withValues(alpha: 0.30),
        color.withValues(alpha: 0.06)
      ],
      stops: const [0.15, 0.5, 0.85],
      transform: GradientRotation(progress * math.pi * 2),
    ).createShader(rect);

    final glow = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final outer = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 2
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4);

    canvas.drawRRect(rrect, outer);
    canvas.drawRRect(rrect, glow);
  }

  @override
  bool shouldRepaint(covariant _NeonBorderPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.stroke != stroke ||
      old.radius != radius;
}

class _HoverScale extends StatelessWidget {
  final Widget child;
  final RxBool _hover = false.obs;
  _HoverScale({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MouseRegion(
        onEnter: (_) => _hover.value = true,
        onExit: (_) => _hover.value = false,
        child: AnimatedScale(
          scale: _hover.value ? 1.005 : 1.0,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          child: child,
        ),
      ),
    );
  }
}

