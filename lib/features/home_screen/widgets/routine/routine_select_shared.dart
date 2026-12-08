import 'package:flutter/material.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../model/yoga_pose.dart';
import 'routine_select_yoga_list.dart';

Color accentForLevel(String difficulty) {
  if (difficulty.contains('beginner')) return AppColors.teal500;
  if (difficulty.contains('intermediate')) return AppColors.teal700;
  if (difficulty.contains('advanced')) return AppColors.teal900;
  return AppColors.teal900;
}

Widget chip(BuildContext context, IconData icon, String text) {
  final cs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: cs.outlineVariant),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: cs.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: TextStyle(
              color: cs.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.0,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget chipLimited(
  BuildContext context,
  IconData icon,
  String text,
  double maxWidth,
) {
  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: LayoutBuilder(
      builder: (context, c) {
        final tooNarrow = c.maxWidth < 48; // ~14 icon + paddings
        if (tooNarrow) {
          final cs = Theme.of(context).colorScheme;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Icon(icon, size: 14, color: cs.onSurfaceVariant),
          );
        }
        return chip(context, icon, text);
      },
    ),
  );
}

Widget statChip(
  BuildContext context,
  IconData icon,
  String text,
  Color accent,
) {
  final cs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: accent.withValues(alpha: 0.45)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: cs.onSurface),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: TextStyle(
              color: cs.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 12,
              height: 1.0,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget dayBadge(BuildContext context, int count, Color accent) {
  final label = count == 1 ? '1 day' : '$count days';
  return Material(
    color: AppColors.transparent,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.75),
            accent.withValues(alpha: 0.55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
              color: accent.withValues(alpha: 0.35),
              blurRadius: 12,
              spreadRadius: 1,
              offset: const Offset(0, 4)),
          BoxShadow(
              color: AppColors.black.withValues(alpha: 0.12),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.event_available_rounded, size: 15, color: AppColors.white),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 0.3)),
        ],
      ),
    ),
  );
}

int dayNumber(String key) {
  final m = RegExp(r'(\d+)').firstMatch(key);
  return m != null ? int.tryParse(m.group(1)!) ?? 0 : 0;
}

String prettyDay(String key) {
  final n = dayNumber(key);
  return n > 0 ? 'Day $n' : key;
}

Future<void> safePop<T>(BuildContext context, [T? result]) async {
  final rootNav = Navigator.of(context, rootNavigator: true);
  if (rootNav.canPop()) {
    rootNav.pop<T>(result);
    return;
  }
  final nav = Navigator.of(context);
  if (nav.canPop()) {
    nav.pop<T>(result);
  }
}

void showRoutinePreviewSheet(
  BuildContext context,
  dynamic r, // YogaRoutine
  Map<int, dynamic> poseMap, // YogaPose map
  Color accent,
  List<int> allowedDays, {
  VoidCallback? onSelect,
  bool isSelected = false,
  bool isSaving = false,
}) {
  final cs = Theme.of(context).colorScheme;
  showAppModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: cs.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (context, controller) {
          return BottomSheetSafeBody(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    children: [
                      Row(
                        children: [
                          Icon(Icons.self_improvement_rounded, color: accent),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(r.name,
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: cs.onSurface))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (r.metadata != null && r.metadata!.isNotEmpty)
                        YogaList(
                          routine: r,
                          poseMap: poseMap.cast<int, YogaPose>(),
                          accent: accent,
                          allowedDays: allowedDays,
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    border: Border(
                      top: BorderSide(color: cs.outlineVariant, width: 1),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onSelect != null) ...[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: 0.85),
                                accent.withValues(alpha: 0.65),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: (isSelected || isSaving)
                                  ? null
                                  : () {
                                      safePop(context);
                                      onSelect();
                                    },
                              icon: (isSaving)
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.white),
                                    )
                                  : Icon(
                                      isSelected
                                          ? Icons.check_circle_rounded
                                          : Icons.add_circle_rounded,
                                      color: AppColors.white),
                              label: Text(
                                  isSaving
                                      ? 'Saving...'
                                      : (isSelected
                                          ? 'Selected'
                                          : 'Select This Routine'),
                                  style: const TextStyle(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: (isSelected || isSaving)
                                    ? AppColors.grey400
                                    : AppColors.transparent,
                                shadowColor: AppColors.transparent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => safePop(context),
                          icon: Icon(Icons.close_rounded, color: cs.onSurface),
                          label: Text('Close',
                              style: TextStyle(
                                  color: cs.onSurface,
                                  fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: cs.outlineVariant),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
