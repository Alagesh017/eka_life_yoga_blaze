// ignore_for_file: unused_element, use_build_context_synchronously
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/org/org_membership_prefs.dart';
import '../../../../styles/themes/app_button_theme.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../controller/home_controller.dart';
import 'routine_select_header_widgets.dart';

// Helper implementations moved to `routine_select_header_widgets.dart`.

// Visual helpers and sub-widgets are extracted to
// `routine_select_header_widgets.dart` and imported above.

class RoutineSelectHeader extends StatelessWidget {
  final TextEditingController searchCtl;
  final Rx<String?> difficulty;
  final ValueChanged<String?> onDifficultyChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onClosePressed;
  final List<int> allowedDays;
  final Color headerColor;
  final bool flatChrome;
  final bool hideCloseButton;
  final bool relocateActionsToAppBar;
  final void Function(VoidCallback openEditDays)? bindOpenEditDays;
  final RxList<int> _localAllowedDays;

  RoutineSelectHeader({
    super.key,
    required this.searchCtl,
    required this.difficulty,
    required this.onDifficultyChanged,
    required this.onRefresh,
    required this.onClosePressed,
    required this.allowedDays,
    required this.headerColor,
    this.flatChrome = false,
    this.hideCloseButton = false,
    this.relocateActionsToAppBar = false,
    this.bindOpenEditDays,
  }) : _localAllowedDays = List<int>.from(allowedDays).obs;

  List<DayOption> _coerceDays(List<Map<String, dynamic>> raw) {
    final filtered = raw.where((e) => e['delete_status'] != true).toList();
    final base = filtered.isNotEmpty
        ? filtered
        : List.generate(7, (i) {
            const short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
            const full = [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
              'Sunday'
            ];
            final id = i + 1;
            return {
              'id': id,
              'short_name': short[i],
              'day_name': full[i],
              'delete_status': false,
            };
          });
    final parsed = <DayOption>[];
    for (final d in base) {
      final id = (d['id'] as num?)?.toInt();
      if (id == null) continue;
      parsed.add(DayOption(
        id: id,
        shortName: (d['short_name'] as String?)?.trim(),
        name: (d['day_name'] as String?)?.trim(),
      ));
    }
    parsed.sort((a, b) => a.id.compareTo(b.id));
    return parsed;
  }

  Future<void> _openEditDaysSheet(BuildContext context) async {
    if (OrgMembershipPrefs.lockMemberProgram) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Workout days are managed by your organisation.',
          ),
        ),
      );
      return;
    }
    final raw = HomeController.to.state.days.toList();
    final days = _coerceDays(raw);
    final Set<int> selected = _localAllowedDays.toSet();

    final result = await showAppModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomeScreenTheme.routinePickerSurface(context),
      builder: (ctx) => BottomSheetSafeBody(
        child: EditDaysSheetLite(
          days: days,
          initialSelected: selected,
          headerColor: headerColor,
          compact: flatChrome,
        ),
      ),
    );

    if (result == null) return;

    final beforeDays = _localAllowedDays.toList()..sort();
    final intList = result.where((e) => e >= 1 && e <= 7).toSet().toList()
      ..sort();

    final prevSet = _localAllowedDays.toSet();
    final nextSet = intList.toSet();

    // Check if days changed - either count changed OR specific days changed
    final daysChanged = !setEquals(prevSet, nextSet);

    // If no change, just close
    if (!daysChanged) return;

    // Check if there's a currently selected routine (check both SharedPreferences and HomeController)
    final routineJsonStr =
        Globals.sharedPreferences.getString('selectedRoutineJson');
    final routineId = Globals.sharedPreferences.getInt('selected_routine_id') ??
        Globals.sharedPreferences.getInt('selected_routine');

    // Also check HomeController state in case SharedPreferences was cleared but state wasn't
    final controllerRoutineId = HomeController.to.state.selectedRoutineId.value;
    final effectiveRoutineId =
        routineId ?? (controllerRoutineId > 0 ? controllerRoutineId : null);
    final controllerRoutineName =
        HomeController.to.state.selectedRoutineName.value;

    final hasSelectedRoutine =
        routineJsonStr != null || effectiveRoutineId != null;

    // NEW LOGIC: Check if day count changed
    final dayCountChanged = prevSet.length != nextSet.length;

    

    // Check if routine's days_list also matches - if so, no update needed
    bool routineAlreadyMatches = false;
    if (hasSelectedRoutine && routineJsonStr != null) {
      try {
        final routineJson = jsonDecode(routineJsonStr) as Map<String, dynamic>;
        final oldDaysList = routineJson['days_list'] ?? routineJson['daysList'];

        final oldDaysSet = (oldDaysList is List)
            ? oldDaysList
                .map((e) => int.tryParse('$e'))
                .whereType<int>()
                .toSet()
            : <int>{};

        // If user's new preference matches routine's existing days_list, no update needed
        routineAlreadyMatches = setEquals(oldDaysSet, nextSet);

        if (routineAlreadyMatches) {}
      } catch (_) {
        // If parsing fails, continue with update
      }
    }

    // Determine action based on day count change:
    // - If day count changed: clear routine (if exists) and show warning
    // - If day count same but days different: update routine (if exists) or just confirm change
    if (dayCountChanged) {
      // Day count changed - show warning and clear routine if it exists
      if (context.mounted) {
        final currentRoutineName =
            Globals.sharedPreferences.getString('selectedRoutineName') ??
                (controllerRoutineName.isNotEmpty
                    ? controllerRoutineName
                    : 'Current Routine');
        final shouldProceed = await _showDayChangeWarning(
          context,
          before: beforeDays,
          after: intList,
          willRemoveRoutine: hasSelectedRoutine,
          routineName: hasSelectedRoutine ? currentRoutineName : null,
        );
        if (shouldProceed != true) return;
      }
    } else if (!routineAlreadyMatches) {
      // Day count same but specific days changed - show warning
      if (context.mounted) {
        final currentRoutineName = Globals.sharedPreferences
                .getString('selectedRoutineName') ??
            (controllerRoutineName.isNotEmpty ? controllerRoutineName : null);
        final shouldProceed = await _showDayChangeWarning(
          context,
          before: beforeDays,
          after: intList,
          willRemoveRoutine: false,
          routineName: hasSelectedRoutine ? currentRoutineName : null,
        );
        if (shouldProceed != true) return;
      }
    }

    showDialog(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final userId = Globals.sharedPreferences.getString('user_id') ?? '';

    // Update user's day preference on server
    var serverOk = true;
    if (userId.isNotEmpty) {
      serverOk = await UserService.updateDayList(userId, intList);
    }

    if (!serverOk) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update day list on server')),
      );
      return;
    }

    // Update or clear routine based on day count change
    if (hasSelectedRoutine && dayCountChanged) {
      // Day count changed - CLEAR the routine selection
      try {
        await Globals.sharedPreferences.remove('selectedRoutineJson');
        await Globals.sharedPreferences.remove('selected_routine_id');
        await Globals.sharedPreferences.remove('selected_routine');
        await Globals.sharedPreferences.remove('selectedRoutineId');
        await Globals.sharedPreferences.remove('selectedRoutineName');
        await Globals.sharedPreferences.remove('selectedRoutineLevel');
        // Set flag so modal knows routine was cleared
        await Globals.sharedPreferences
            .setBool('routine_cleared_in_session', true);

        // Clear from HomeController state to prevent stale data display
        if (effectiveRoutineId != null) {
          HomeController.to.state.routineById.remove(effectiveRoutineId);
        }
        HomeController.to.state.selectedRoutineId.value = 0;
        HomeController.to.state.selectedRoutineName.value = '';
        HomeController.to.state.selectedRoutineLevel.value = '';
      } catch (e) {
        debugPrint('Failed to clear routine: $e');
      }
    } else if (hasSelectedRoutine &&
        routineJsonStr != null &&
        routineId != null &&
        !routineAlreadyMatches &&
        !dayCountChanged) {
      // Day count same but days different - redistribute yogas based on sorted day order
      try {
        final routineJson = jsonDecode(routineJsonStr) as Map<String, dynamic>;
        final oldDaysList = routineJson['days_list'] ?? routineJson['daysList'];

        List<int> oldDays = [];
        if (oldDaysList is List) {
          oldDays = oldDaysList
              .map((e) => int.tryParse('$e'))
              .whereType<int>()
              .toList();
        }

        // Sort the new day list to maintain chronological order
        final sortedNewDays = List<int>.from(intList)..sort();

        // Need to reorganize yoga_metadata to match new day order
        // Example: Old [1,3,5] (Mon,Wed,Fri) → New [1,5,6] (Mon,Fri,Sat)
        // Old metadata: day1=Mon(3), day2=Wed(2), day3=Fri(4)
        // New metadata: day1=Mon(3), day2=Fri(4), day3=Sat(2)

        final yogaMetadata = routineJson['yoga_metadata'];
        if (yogaMetadata is Map) {
          final oldMetadata = Map<String, dynamic>.from(yogaMetadata);
          final newMetadata = <String, dynamic>{};

          // Track which old positions have been used
          final usedOldPositions = <int>{};

          // For each new sorted day, find its old position and copy that metadata
          for (int newPos = 0; newPos < sortedNewDays.length; newPos++) {
            final newDay = sortedNewDays[newPos];
            final newDayKey = 'day ${newPos + 1}';

            // Find where this day was in the old list
            final oldPos = oldDays.indexOf(newDay);

            if (oldPos >= 0) {
              // This day existed before, copy its metadata from the same position
              final oldDayKey = 'day ${oldPos + 1}';
              newMetadata[newDayKey] = oldMetadata[oldDayKey];
              usedOldPositions.add(oldPos);
            } else {
              // This is a new day (replaced one), find which day was removed at this position
              // and use that day's metadata for the new day at this position
              // We want to use the metadata from the same position (newPos) if it hasn't been used
              if (!usedOldPositions.contains(newPos) &&
                  newPos < oldDays.length) {
                final oldDayKey = 'day ${newPos + 1}';
                newMetadata[newDayKey] = oldMetadata[oldDayKey];
                usedOldPositions.add(newPos);
              } else {
                // Find any unused position from the old metadata
                for (int i = 0; i < oldDays.length; i++) {
                  if (!usedOldPositions.contains(i)) {
                    final oldDayKey = 'day ${i + 1}';
                    newMetadata[newDayKey] = oldMetadata[oldDayKey];
                    usedOldPositions.add(i);
                    break;
                  }
                }
              }
            }
          }

          routineJson['yoga_metadata'] = newMetadata;
        }

        // Update the routine's days_list with sorted days
        routineJson['days_list'] = sortedNewDays;
        routineJson['daysList'] = sortedNewDays;

        // Update local SharedPreferences with new routine JSON
        await Globals.sharedPreferences.setString(
          'selectedRoutineJson',
          jsonEncode(routineJson),
        );
      } catch (e) {
        debugPrint('Failed to update routine days_list: $e');
      }
    }

    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();

    // Local mirrors
    final stringDays = intList.map((e) => e.toString()).toList();
    await _writeDayListMirrors(stringDays);

    // Update header chips
    _localAllowedDays.assignAll(intList);

    // Refresh HomeController to update day stripe immediately
    await HomeController.to.refreshUserDayPrefs();

    // Force recompute routine mappings to reflect day changes
    HomeController.to.state.routinesByDayId.clear();
    if (hasSelectedRoutine && !dayCountChanged && routineId != null) {
      // Only recompute if routine wasn't cleared
      final routine = HomeController.to.state.routineById[routineId];
      if (routine != null) {
        // Trigger recompute with updated routine
        HomeController.to.state.routineById[routineId] = routine;
      }
    }

    // Refresh model (stay on picker)
    await onRefresh();

    // No notification popup - just silently update
  }

  @override
  Widget build(BuildContext context) {
    final openEditDays = bindOpenEditDays;
    if (openEditDays != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          openEditDays(() => _openEditDaysSheet(context));
        }
      });
    }

    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final onHeader = flatChrome
        ? HomeScreenTheme.headingText(context)
        : autoOnColor(mixWithTeal(headerColor));
    final outline = cs.outlineVariant.withValues(alpha: flatChrome ? 0.22 : 0.34);
    final fieldFill = flatChrome
        ? cs.surface.withValues(alpha: 0.35)
        : cs.surfaceContainerHigh.withValues(alpha: 0.60);

    final searchField = Semantics(
      label: 'Search routines',
      textField: true,
      child: TextField(
        controller: searchCtl,
        textInputAction: TextInputAction.search,
        cursorColor: cs.onSurface,
        style: textTheme.bodyMedium?.copyWith(color: cs.onSurface),
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.search_rounded,
              color: cs.onSurface.withValues(alpha: 0.92)),
          hintText: flatChrome ? 'Search routines' : 'Search routines',
          hintStyle: textTheme.bodyMedium
              ?.copyWith(color: cs.onSurface.withValues(alpha: 0.70)),
          isDense: true,
          filled: true,
          fillColor: fieldFill,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: outline)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: outline)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: flatChrome
                    ? AppColors.white.withValues(alpha: 0.28)
                    : cs.primary,
                width: flatChrome ? 1 : 1.8,
              )),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: searchCtl,
            builder: (_, v, __) => v.text.isEmpty
                ? const SizedBox.shrink()
                : Tooltip(
                    message: 'Clear',
                    child: IconButton(
                      icon: Icon(Icons.clear_rounded,
                          color: cs.onSurface.withValues(alpha: 0.92)),
                      onPressed: () => searchCtl.clear(),
                    ),
                  ),
          ),
        ),
      ),
    );



    final editButton = OrgMembershipPrefs.lockMemberProgram
        ? const SizedBox.shrink()
        : Tooltip(
            message: 'Edit days',
            child: IconButton(
              onPressed: () => _openEditDaysSheet(context),
              icon: Icon(Icons.edit_calendar_rounded, color: onHeader),
            ),
          );

    final refreshButton = Tooltip(
      message: 'Refresh',
      child: IconButton(
        onPressed: () async => await onRefresh(),
        icon: Icon(Icons.refresh_rounded, color: onHeader),
      ),
    );

    final closeButton = Tooltip(
      message: 'Close',
      child: IconButton(
        onPressed: () => onClosePressed(),
        icon: Icon(Icons.close_rounded, color: onHeader),
      ),
    );

    final panel = LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 640;

          Widget buildHeaderActions() {
            if (flatChrome) {
              return RoutineSelectIntroCard(
                textColor: onHeader,
                subTextColor: onHeader.withValues(alpha: 0.82),
              );
            }
            return Row(children: [
              Expanded(
                child: HeaderTitle(
                  textColor: onHeader,
                  subTextColor: onHeader.withValues(alpha: 0.92),
                ),
              ),
              if (!relocateActionsToAppBar) ...[
                editButton,
                refreshButton,
              ],
              if (!hideCloseButton) closeButton,
            ]);
          }

          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildHeaderActions(),
                if (flatChrome) const SizedBox(height: 16),
                if (!flatChrome) const SizedBox(height: 12),
                if (!flatChrome)
                  Obx(
                    () {
                      final count = _localAllowedDays.length;
                      return DaysBadge(
                        allowedDays: _localAllowedDays.take(count).toList(),
                        onTap: OrgMembershipPrefs.lockMemberProgram
                            ? null
                            : () => _openEditDaysSheet(context),
                      );
                    },
                  ),
                if (!flatChrome) const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: searchField),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Obx(
                    () => DifficultyChips(
                      value: difficulty.value,
                      onChanged: onDifficultyChanged,
                      premiumDark: flatChrome,
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildHeaderActions(),
              if (flatChrome) const SizedBox(height: 16),
              if (!flatChrome) const SizedBox(height: 12),
              if (!flatChrome)
                Obx(
                  () {
                    final count = _localAllowedDays.length;
                    return DaysBadge(
                      allowedDays: _localAllowedDays.take(count).toList(),
                      onTap: OrgMembershipPrefs.lockMemberProgram
                          ? null
                          : () => _openEditDaysSheet(context),
                    );
                  },
                ),
              if (!flatChrome) const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: searchField),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Obx(
                  () => DifficultyChips(
                    value: difficulty.value,
                    onChanged: onDifficultyChanged,
                    premiumDark: flatChrome,
                  ),
                ),
              ),
            ],
          );
        },
    );

    if (flatChrome) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: panel,
      );
    }

    return GlassyBar(
      baseColor: headerColor,
      child: panel,
    );
  }
}

// Note: DayOption, EditDaysSheetLite, DifficultyChips, HeaderTitle,
// DaysBadge and GlassyBar are provided by
// `routine_select_header_widgets.dart`.

Future<void> _writeDayListMirrors(
  List<String> days,
) async {
  await Globals.sharedPreferences.setStringList('day_list', days);
  final ints = days
      .map((s) => int.tryParse(s) ?? -1)
      .where((e) => e >= 1 && e <= 7)
      .toList();
  await Globals.sharedPreferences.setString('day_list_json', jsonEncode(ints));
}

Future<bool?> _showDayChangeWarning(
  BuildContext context, {
  required List<int> before,
  required List<int> after,
  required bool willRemoveRoutine,
  String? routineName,
}) async {
  String nameFor(int d) {
    const m = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun'
    };
    return m[d] ?? '$d';
  }

  final tt = Theme.of(context).textTheme;
  final cs = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  final dialogBg = HomeScreenTheme.cardSurface(context);
  final headerGradientBegin = isDark
      ? AppColors.teal800.withValues(alpha: 0.55)
      : AppColors.teal200.withValues(alpha: 0.45);
  final headerGradientEnd = isDark
      ? AppColors.teal900.withValues(alpha: 0.35)
      : AppColors.teal100.withValues(alpha: 0.35);
  final iconCircleBg =
      isDark ? cs.surfaceContainerHighest : AppColors.white;
  final accentIconColor = HomeScreenTheme.detailPrimary(context);
  final titleColor = HomeScreenTheme.headingText(context);
  final bodyColor = HomeScreenTheme.mutedText(context);
  final chipBg = cs.surface;
  final chipBorder = cs.outlineVariant;
  final selectedChipColors = isDark
      ? [AppColors.teal600, AppColors.teal700]
      : [AppColors.teal500, AppColors.teal600];
  final infoSurface = HomeScreenTheme.accentSurface(context);
  final infoBorder = isDark
      ? AppColors.teal700.withValues(alpha: 0.45)
      : AppColors.teal200.withValues(alpha: 0.6);

  return await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: dialogBg,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: dialogBg,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Header with gradient
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  headerGradientBegin,
                  headerGradientEnd,
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconCircleBg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.teal500.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.calendar_month_rounded,
                    color: accentIconColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Change Practice Days?',
                    style: tt.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Content
          Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      willRemoveRoutine && routineName != null
                          ? 'Changing the number of practice days will remove your current routine. You will need to select a new routine after this change.'
                          : willRemoveRoutine
                              ? 'Changing the number of practice days. You will need to select a routine for your new schedule.'
                              : 'Your practice days are changing, but your current routine will remain active and adapt to the new schedule.',
                      style: tt.bodyMedium?.copyWith(
                        color: bodyColor,
                        height: 1.4,
                      ),
                    ),
                    if (willRemoveRoutine && routineName != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cs.errorContainer.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: cs.error.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: cs.error,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Routine to be removed:',
                                    style: tt.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: cs.error,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    routineName,
                                    style: tt.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: cs.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: infoSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: infoBorder,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.event_available_rounded,
                                  size: 18, color: accentIconColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Current routine days:',
                                  style: tt.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: before
                                .map((d) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: chipBg,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: chipBorder,
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        nameFor(d),
                                        style: tt.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: bodyColor,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Icon(Icons.event_rounded,
                                  size: 18, color: accentIconColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'New practice days:',
                                  style: tt.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: after
                                .map((d) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: selectedChipColors,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.teal500
                                                .withValues(alpha: 0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        nameFor(d),
                                        style: tt.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (willRemoveRoutine)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cs.tertiaryContainer.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: cs.tertiary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_rounded,
                              size: 18,
                              color: cs.onTertiaryContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'After changing, you\'ll need to select a new routine.',
                                style: tt.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: cs.onTertiaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: infoSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: accentIconColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: accentIconColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Your routine will be automatically updated. No need to select a new routine.',
                                style: tt.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: titleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    AppButtonTheme.sheetDualActions(
                      context: ctx,
                      onCancel: () => Navigator.of(ctx).pop(false),
                      onConfirm: () => Navigator.of(ctx).pop(true),
                      confirmLabel: 'Change Days',
                      useFilledConfirm: true,
                    ),
                  ])),
        ]),
      ),
    ),
  );
}

Future<void> _showChangeNotice(
  BuildContext context, {
  required List<int> before,
  required List<int> after,
  required bool routineCleared,
  bool routineUpdated = false,
  required Color headerColor,
}) async {
  String nameFor(int d) {
    const m = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun'
    };
    return m[d] ?? '$d';
  }

  final added = after.toSet().difference(before.toSet()).toList()..sort();
  final removed = before.toSet().difference(after.toSet()).toList()..sort();

  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;

  await showGeneralDialog(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true, // tap outside also closes
    barrierLabel: 'Days updated',
    barrierColor: AppColors.black,
    transitionDuration: Duration.zero,
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, anim, _, __) {
      final fade = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      final scale = Tween<double>(begin: 0.94, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOutBack))
          .animate(anim);

      Color onHeader(Color base) {
        final b = ThemeData.estimateBrightnessForColor(base);
        return b == Brightness.dark ? AppColors.white : AppColors.black;
      }

      Widget dayChip(String label, {Color? bg, Color? fg, IconData? icon}) {
        return Chip(
          labelPadding: const EdgeInsets.symmetric(horizontal: 6),
          avatar: icon == null
              ? null
              : Icon(icon, size: 16, color: fg ?? cs.onSecondaryContainer),
          label: Text(
            label,
            style: tt.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: fg ?? cs.onSecondaryContainer,
            ),
          ),
          backgroundColor: bg ?? cs.secondaryContainer,
          side: BorderSide(
              color: (fg ?? cs.onSecondaryContainer).withValues(alpha: 0.18)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        );
      }

      final blended = Color.alphaBlend(
          AppColors.primaryColor.withValues(alpha: 0.36), headerColor);

      return Stack(
        fit: StackFit.expand,
        children: [
          BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
            child: const SizedBox.expand(),
          ),
          Center(
            child: FadeTransition(
              opacity: fade,
              child: ScaleTransition(
                scale: scale,
                child: Material(
                  color: AppColors.transparent,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: cs.surface.withValues(alpha: 0.98),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cs.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.black.withValues(alpha: 0.12),
                            blurRadius: 24,
                            offset: const Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(18)),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          blended.withValues(alpha: 0.88),
                                          headerColor.withValues(alpha: 0.88),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: BackdropFilter(
                                    filter: ui.ImageFilter.blur(
                                        sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                        color: AppColors.white
                                            .withValues(alpha: 0.05)),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 12, 10, 12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: [
                                              AppColors.white
                                                  .withValues(alpha: 0.88),
                                              AppColors.white
                                                  .withValues(alpha: 0.72),
                                            ],
                                          ),
                                        ),
                                        child: Icon(
                                            Icons.calendar_month_rounded,
                                            color: blended.withValues(
                                                alpha: 0.95)),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Practice days updated',
                                          style: tt.titleMedium?.copyWith(
                                            color: onHeader(blended),
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text('Before',
                                              style: tt.labelMedium?.copyWith(
                                                  fontWeight: FontWeight.w800)),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            alignment: WrapAlignment.center,
                                            children: before
                                                .map((d) => dayChip(nameFor(d)))
                                                .toList(),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6),
                                      child: Icon(Icons.arrow_forward_rounded,
                                          size: 20, color: cs.onSurfaceVariant),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text('After',
                                              style: tt.labelMedium?.copyWith(
                                                  fontWeight: FontWeight.w800)),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            alignment: WrapAlignment.center,
                                            children: after
                                                .map((d) => dayChip(nameFor(d)))
                                                .toList(),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (added.isNotEmpty || removed.isNotEmpty)
                                  Center(
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        if (added.isNotEmpty)
                                          ...added.map((d) => dayChip(
                                                'Added ${nameFor(d)}',
                                                bg: cs.surface,
                                                fg: cs.primary,
                                                icon: Icons.add_rounded,
                                              )),
                                        if (removed.isNotEmpty)
                                          ...removed.map((d) => dayChip(
                                                'Removed ${nameFor(d)}',
                                                bg: cs.surfaceContainerHighest,
                                                fg: AppColors
                                                    .removeSelectedColor,
                                                icon: Icons.remove_rounded,
                                              )),
                                      ],
                                    ),
                                  ),
                                if (routineCleared) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: cs.primaryContainer
                                          .withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: cs.primary
                                              .withValues(alpha: 0.25)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.warning_amber_rounded,
                                            color: AppColors.red600),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Old routine was removed. Please select a new routine.',
                                            style: tt.bodySmall?.copyWith(
                                              color: cs.onPrimaryContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ] else if (routineUpdated) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: HomeScreenTheme.accentSurface(
                                          context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: HomeScreenTheme.detailPrimary(
                                                  context)
                                              .withValues(alpha: 0.35)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.check_circle_rounded,
                                            color: HomeScreenTheme.detailPrimary(
                                                context),
                                            size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Your routine has been updated with the new practice days.',
                                            style: tt.bodySmall?.copyWith(
                                              color: HomeScreenTheme.headingText(
                                                  context),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ] else ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: cs.primaryContainer
                                          .withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: cs.primary
                                              .withValues(alpha: 0.35)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.info_rounded,
                                            color: cs.primary, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Practice days updated. Your routine already matches these days.',
                                            style: tt.bodySmall?.copyWith(
                                              color: cs.onPrimaryContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () =>
                                    Navigator.of(ctx, rootNavigator: true)
                                        .pop(),
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: const Text('OK'),
                              ),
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
        ],
      );
    },
  );
}
