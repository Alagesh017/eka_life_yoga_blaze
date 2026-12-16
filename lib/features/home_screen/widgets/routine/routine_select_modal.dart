// ignore_for_file: deprecated_member_use, use_build_context_synchronously
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/http_client_interface/request_from_uri.dart';
import '../../../../styles/themes/app_button_theme.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../model/yoga_pose.dart';
import '../../model/yoga_routine.dart';
import '../../service/routine_service.dart';
import '../../service/user_service.dart';
import '../../service/yoga_service.dart';
import '../../service/routine_expiry_service.dart';
import 'routine_select_header.dart';
import 'routine_select_grid_tab.dart';
import 'routine_select_shared.dart';
import 'routine_program_duration_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../custom_routines/view/create_routine_page.dart';
import '../../../custom_routines/service/routines_service.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../app/core/http_client_interface/api_client.dart';

class RoutineSelectModal extends StatelessWidget {
  final String routinesEndpoint;
  final String yogaDetailsEndpoint;
  final ValueChanged<YogaRoutine> onSelected;

  final bool allowWhenSelected;
  final bool fullPage;
  final void Function(Future<void> Function() reload)? bindReload;
  final void Function(VoidCallback openEditDays)? bindOpenEditDays;

  RoutineSelectModal({
    super.key,
    required this.routinesEndpoint,
    required this.yogaDetailsEndpoint,
    required this.onSelected,
    this.allowWhenSelected = false,
    this.fullPage = false,
    this.bindReload,
    this.bindOpenEditDays,
  }) {
    _searchCtl.addListener(() {
      _query.value = _searchCtl.text.trim().toLowerCase();
    });
  }

  final Rxn<Future<_RoutineBundle>> _future = Rxn<Future<_RoutineBundle>>();
  final TextEditingController _searchCtl = TextEditingController();
  final RxString _query = ''.obs;
  final RxnString _difficulty = RxnString();
  final RxBool _saving = false.obs;
  final RxnInt _savingId = RxnInt();
  final RxList<int> _displayDays = <int>[].obs;
  final RxBool _routineClearedDuringSession = false.obs;
  final RxBool _initialized = false.obs;

  Future<void> _ensureInit(BuildContext context) async {
    if (_initialized.value) return;
    _initialized.value = true;

    if (!allowWhenSelected) {
      final existingSelected =
          Globals.sharedPreferences.getInt('selected_routine') ??
              Globals.sharedPreferences.getInt('selectedRoutineId') ??
              Globals.sharedPreferences.getInt('selected_routine_id');
      if ((existingSelected ?? 0) > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!context.mounted) return;
          await safePop(context);
        });
        return;
      }
    }

    final days = await _readAllowedDays();
    _displayDays.assignAll([...days]..sort());
    _future.value = _load();
    bindReload?.call(_reload);
  }

  Future<void> _reload() async {
    // Check if routine was cleared during day editing
    final wasCleared =
        Globals.sharedPreferences.getBool('routine_cleared_in_session') ??
            false;
    if (wasCleared) {
      _routineClearedDuringSession.value = true;
      // Don't remove the flag here - let it persist across multiple day changes
      // It will be cleaned up when modal closes or when new routine is selected
    }

    final days = await _readAllowedDays();
    _displayDays.assignAll([...days]..sort());
    _future.value = _load();
  }

  Future<List<int>> _readAllowedDays() async {
    final jsonStr = Globals.sharedPreferences.getString('day_list_json');
    List<int> days = [];
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          days = decoded
              .map((e) {
                if (e is int) return e;
                if (e is num) return e.toInt();
                if (e is String) return int.tryParse(e) ?? -1;
                return -1;
              })
              .where((e) => e >= 1 && e <= 7)
              .toList();
        }
      } catch (_) {}
    }
    if (days.isEmpty) {
      final strList =
          Globals.sharedPreferences.getStringList('day_list') ?? const [];
      days = strList
          .map((s) => int.tryParse(s) ?? -1)
          .where((e) => e >= 1 && e <= 7)
          .toList();
    }
    return days;
  }

  bool _matchesDifficulty(String routineDifficulty, String filterDifficulty) {
    final routine = routineDifficulty.toLowerCase().trim();
    final filter = filterDifficulty.toLowerCase().trim();

    // Exact match
    if (routine == filter) return true;

    // Map common variations
    if (filter == 'beginner' || filter == 'easy') {
      return routine.contains('beginner') || routine.contains('easy');
    }
    if (filter == 'medium' || filter == 'intermediate') {
      return routine.contains('medium') || routine.contains('intermediate');
    }
    if (filter == 'hard' || filter == 'advanced') {
      return routine.contains('hard') || routine.contains('advanced');
    }

    return false;
  }

  int? _toIsoDay(dynamic v) {
    if (v == null) return null;
    if (v is int) {
      if (v >= 0 && v <= 6) {
        final iso = v == 0 ? 7 : v;
        return (iso >= 1 && iso <= 7) ? iso : null;
      }
      return (v >= 1 && v <= 7) ? v : null;
    }
    if (v is num) return _toIsoDay(v.toInt());
    final s = '$v'.trim().toLowerCase();
    final asInt = int.tryParse(s);
    if (asInt != null) return _toIsoDay(asInt);
    const byName = {
      'mon': 1,
      'monday': 1,
      'tue': 2,
      'tues': 2,
      'tuesday': 2,
      'wed': 3,
      'weds': 3,
      'wednesday': 3,
      'thu': 4,
      'thur': 4,
      'thurs': 4,
      'thursday': 4,
      'fri': 5,
      'friday': 5,
      'sat': 6,
      'saturday': 6,
      'sun': 7,
      'sunday': 7,
      '0': 7,
      '1': 1,
      '2': 2,
      '3': 3,
      '4': 4,
      '5': 5,
      '6': 6,
    };
    return byName[s];
  }

  int _extractRoutineDaysCount(Map<String, dynamic> raw) {
    final arrayKeys = [
      'days',
      'day_ids',
      'weekday_ids',
      'weekdays',
      'available_days',
      'routine_days',
      'days_list',
      'daysList',
    ];
    for (final k in arrayKeys) {
      final v = raw[k];
      if (v is List && v.isNotEmpty) {
        final set = v.map(_toIsoDay).whereType<int>().toSet();
        if (set.isNotEmpty) return set.length;
      }
    }
    final singleKeys = [
      'day_id',
      'iso_weekday',
      'weekday_id',
      'weekday',
      'day',
      'week_day',
      'dayOfWeek',
      'dow',
    ];
    for (final k in singleKeys) {
      if (raw.containsKey(k)) {
        final d = _toIsoDay(raw[k]);
        if (d != null) return 1;
      }
    }
    final meta = raw['yoga_metadata'];
    if (meta is Map) {
      int count = 0;
      while (true) {
        final key = 'day ${count + 1}';
        if (!meta.containsKey(key)) break;
        final val = meta[key];
        if (val != null) {
          count++;
        } else {
          break;
        }
      }
      if (count > 0) return count;
    }
    return 0;
  }

  Future<_RoutineBundle> _load() async {
    final routinesUri = () {
      if (_displayDays.isEmpty) {
        return Uri.parse(routinesEndpoint);
      }
      final base = Uri.parse(routinesEndpoint);
      final qp = Map<String, String>.from(base.queryParameters)
        ..['days'] = _displayDays.join(',');
      return base.replace(queryParameters: qp);
    }();

    final cachedBundle = _loadCachedBundle(routinesUri);
    if (cachedBundle != null && cachedBundle.routines.isNotEmpty) {
      _refreshRoutineCachesInBackground(routinesUri);
      return cachedBundle;
    }

    try {
      final posesFuture = _fetchYogaDetailsForModal();
      final decodedRoutines = await apiGetUri(
        routinesUri,
        timeout: const Duration(seconds: 15),
      );
      List<Map<String, dynamic>> rawRoutines;
      if (decodedRoutines is Map<String, dynamic>) {
        final list = (decodedRoutines['data'] as List?) ??
            (decodedRoutines['yoga_routines'] as List?) ??
            const [];
        rawRoutines = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else if (decodedRoutines is List) {
        rawRoutines = decodedRoutines
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        rawRoutines = <Map<String, dynamic>>[];
      }

      final rawPoses = await posesFuture;
      return _buildBundle(rawRoutines, rawPoses);
    } on TimeoutException catch (e) {
      debugPrint('Routines request timed out after 15 seconds: $e');
      final fallback = _loadCachedBundle(routinesUri);
      if (fallback != null && fallback.routines.isNotEmpty) return fallback;
      throw Exception(
          'Connection timed out. Please check your network and try again.');
    } catch (e) {
      debugPrint('Error loading routines: $e');
      final fallback = _loadCachedBundle(routinesUri);
      if (fallback != null && fallback.routines.isNotEmpty) return fallback;
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Unable to load routines. Please try again.');
    }
  }

  String? _userIdFromRoutinesUri(Uri routinesUri) {
    final userId = routinesUri.queryParameters['user_id'];
    return (userId == null || userId.isEmpty) ? null : userId;
  }

  _RoutineBundle? _loadCachedBundle(Uri routinesUri) {
    if (!Get.isRegistered<RoutineService>()) return null;
    final userId = _userIdFromRoutinesUri(routinesUri);
    final rawRoutines =
        Get.find<RoutineService>().getCachedBasicRoutinesSync(userId: userId);
    if (rawRoutines.isEmpty) return null;

    final rawPoses = Get.isRegistered<YogaService>()
        ? Get.find<YogaService>().getCachedYogaMainSync()
        : const <Map<String, dynamic>>[];
    return _buildBundle(rawRoutines, rawPoses);
  }

  void _refreshRoutineCachesInBackground(Uri routinesUri) {
    if (Get.isRegistered<RoutineService>()) {
      unawaited(Get.find<RoutineService>().getBasicRoutines(
        userId: _userIdFromRoutinesUri(routinesUri),
      ));
    }
    if (Get.isRegistered<YogaService>()) {
      unawaited(Get.find<YogaService>().getYogaMain(protected: true));
    }
  }

  Future<List<Map<String, dynamic>>> _fetchYogaDetailsForModal() async {
    try {
      final email = Globals.sharedPreferences.getString('email');
      var urlString = yogaDetailsEndpoint;
      if (email != null && email.isNotEmpty) {
        final uri = Uri.parse(urlString);
        final queryParameters = Map<String, String>.from(uri.queryParameters);
        queryParameters['email'] = email;
        urlString = uri.replace(queryParameters: queryParameters).toString();
      }
      final posesData = await apiGetUri(
        Uri.parse(urlString),
        timeout: const Duration(seconds: 8),
      );
      if (posesData == null) return const <Map<String, dynamic>>[];
      final rawPoses = (posesData is Map<String, dynamic>)
          ? (posesData['data'] as List<dynamic>? ?? <dynamic>[])
          : <dynamic>[];
      return rawPoses
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } on TimeoutException catch (e) {
      debugPrint('Yoga details request timed out after 8 seconds: $e');
      if (Get.isRegistered<YogaService>()) {
        return Get.find<YogaService>().getCachedYogaMainSync();
      }
      return const <Map<String, dynamic>>[];
    } catch (e) {
      debugPrint('Yoga details request error: $e');
      if (Get.isRegistered<YogaService>()) {
        return Get.find<YogaService>().getCachedYogaMainSync();
      }
      return const <Map<String, dynamic>>[];
    }
  }

  _RoutineBundle _buildBundle(
    List<Map<String, dynamic>> rawRoutines,
    List<Map<String, dynamic>> rawPoses,
  ) {
    final selectedCount = _displayDays.length;
    final filteredRaw = (selectedCount > 0)
        ? rawRoutines.where((m) {
            final count = _extractRoutineDaysCount(m);
            return count == selectedCount;
          }).toList()
        : rawRoutines;

    final rawByRoutineId = <int, Map<String, dynamic>>{};
    final routinesList = <YogaRoutine>[];
    for (final e in filteredRaw) {
      final routine = YogaRoutine.fromJson(e);
      routinesList.add(routine);
      rawByRoutineId[routine.id] = e;
    }
    final posesList = rawPoses.map((e) => YogaPose.fromJson(e)).toList();
    final poseMap = {for (final p in posesList) p.id: p};
    return _RoutineBundle(
      routines: routinesList,
      poseMap: poseMap,
      rawByRoutineId: rawByRoutineId,
    );
  }

  bool _isCustomRoutine(YogaRoutine r) {
    final activity = (r.activityType ?? '').toString().toLowerCase();
    final type = r.routineType.toLowerCase();
    return activity.contains('custom') || type.contains('custom');
  }

  Future<void> _openCreateCustomRoutine() async {
    await Globals.sharedPreferences.setBool('isEdit', false);
    await Globals.sharedPreferences.remove('data');
    await Get.to(() => CreateRoutinePage());
    await _reload();
  }

  Future<void> _editCustomRoutine(
    BuildContext context,
    YogaRoutine routine,
    Map<int, Map<String, dynamic>> rawByRoutineId,
  ) async {
    final raw = rawByRoutineId[routine.id];
    if (raw == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not load routine details for editing.'),
          ),
        );
      }
      return;
    }
    await Globals.sharedPreferences.setBool('isEdit', true);
    await Globals.sharedPreferences.setString('data', json.encode(raw));
    await Get.to(() => CreateRoutinePage());
    await _reload();
  }

  Future<void> _confirmDeleteCustomRoutine(
    BuildContext context,
    YogaRoutine routine,
  ) async {
    final selectedRoutineId =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selected_routine_id') ??
            Globals.sharedPreferences.getInt('selectedRoutineId');
    if (selectedRoutineId != null && selectedRoutineId == routine.id) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This routine is active. Select another routine before deleting.',
            ),
          ),
        );
      }
      return;
    }

    final confirmed = await showAppModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.transparent,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return BottomSheetSafeBody(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Material(
              color: cs.surface,
              elevation: 2,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        size: 38, color: AppColors.red),
                    const SizedBox(height: 8),
                    Text(
                      'Delete routine?',
                      style: GoogleFonts.lato(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This action cannot be undone.',
                      style: GoogleFonts.lato(
                        fontSize: 13.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.red600,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Delete'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final service = RoutinesService(Get.find<APIClient>());
      final ok = await service.deleteRoutine(routine.id);
      if (!context.mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Routine deleted successfully')),
        );
        await _reload();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete routine')),
        );
      }
    } catch (e) {
      debugPrint('Delete custom routine error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete routine')),
        );
      }
    }
  }

  Widget _buildRoutineTabList({
    required BuildContext context,
    required _RoutineBundle bundle,
    required List<YogaRoutine> routines,
    required bool customTab,
  }) {
    final poseMap = bundle.poseMap;
    final selectedId = Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id');

    Widget body;
    if (routines.isEmpty) {
      body = EmptyView(
        message: customTab
            ? 'No custom routines yet.\nUse "Create routine" above to add one.'
            : 'No basic routines match the current filters.',
        onClearSearch: customTab
            ? null
            : _query.value.isNotEmpty
                ? () => _searchCtl.clear()
                : null,
      );
    } else {
      body = RoutineSelectGridTab(
        key: ValueKey(
          '${customTab ? 'custom' : 'basic'}_${_displayDays.join(',')}_'
          '${_routineClearedDuringSession.value}_${_difficulty.value}_${_query.value}',
        ),
        routines: routines,
        poseMap: poseMap,
        onSelectPressed: (routine) => _saveAndClose(context, routine),
        savingId: _savingId.value,
        saving: _saving.value,
        allowedDays: _displayDays.toList(),
        selectedRoutineId: selectedId,
        compactListLayout: false,
        showCustomManageActions: customTab,
        onEditRoutine: customTab
            ? (r) => _editCustomRoutine(context, r, bundle.rawByRoutineId)
            : null,
        onDeleteRoutine: customTab
            ? (r) => _confirmDeleteCustomRoutine(context, r)
            : null,
      );
    }

    Widget scrollable(Widget child) {
      return RefreshIndicator(
        onRefresh: _reload,
        color: AppColors.primaryColor,
        child: child,
      );
    }

    if (!customTab) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: scrollable(body),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _openCreateCustomRoutine,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                'Create routine',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(child: scrollable(body)),
        ],
      ),
    );
  }

  Future<void> _saveAndClose(BuildContext context, YogaRoutine routine) async {
    if (_saving.value) return;

    final isCustom = (routine.activityType ?? '').toString().toLowerCase().contains('custom') ||
        routine.routineType.toLowerCase().contains('custom');

    final rawStart = routine.startDate;
    final rawEnd = routine.endDate;
    bool hasEmbeddedDates = false;
    int? embeddedProgramDays;
    String? embeddedStart;
    String? embeddedEnd;
    if (rawStart != null &&
        rawStart.isNotEmpty &&
        rawEnd != null &&
        rawEnd.isNotEmpty) {
      final s = DateTime.tryParse(rawStart);
      final e = DateTime.tryParse(rawEnd);
      if (s != null && e != null && !e.isBefore(s)) {
        hasEmbeddedDates = true;
        embeddedProgramDays = e.difference(s).inDays + 1;
        if (embeddedProgramDays < 1) embeddedProgramDays = 1;
        embeddedStart = rawStart;
        embeddedEnd = rawEnd;
      }
    }

    final programDays = isCustom && hasEmbeddedDates && embeddedProgramDays != null
        ? embeddedProgramDays
        : await showRoutineProgramDurationDialog(context);
    if (programDays == null || !context.mounted) return;

    _saving.value = true;
    _savingId.value = routine.id;

    final userEmail = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_id');
    if (userEmail == null || userEmail.isEmpty) {
      _saving.value = false;
      _savingId.value = null;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No user found. Please sign in again.')),
        );
      }
      return;
    }

    final service = UserService();
    final ok = await service.updateSelectedRoutine(
      userId: userEmail,
      routineId: routine.id,
      programDays: programDays,
      startDate: hasEmbeddedDates && embeddedStart != null
          ? DateTime.tryParse(embeddedStart)
          : null,
      endDate: hasEmbeddedDates && embeddedEnd != null
          ? DateTime.tryParse(embeddedEnd)
          : null,
    );

    if (!ok) {
      _saving.value = false;
      _savingId.value = null;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Failed to save routine. Check network and try again.')),
        );
      }
      return;
    }

    await Globals.sharedPreferences.setInt('selectedRoutineId', routine.id);
    await Globals.sharedPreferences.setInt('selected_routine', routine.id);
    await Globals.sharedPreferences.setInt('selected_routine_id', routine.id);
    await Globals.sharedPreferences
        .setString('selectedRoutineName', routine.name);

    final routineMap = Map<String, dynamic>.from(routine.toJson());
    final Map<String, String> dates;
    if (hasEmbeddedDates &&
        embeddedStart != null &&
        embeddedEnd != null) {
      dates = {'start_date': embeddedStart, 'end_date': embeddedEnd};
    } else {
      dates = routineProgramDatesFromDays(programDays);
    }
    routineMap.addAll(dates);
    routineMap['startDate'] = dates['start_date'];
    routineMap['endDate'] = dates['end_date'];
    routineMap['program_days'] = programDays;
    final routineJson = jsonEncode(routineMap);

    await Globals.sharedPreferences
        .setString('selectedRoutineJson', routineJson);

    // Verify it was saved
    final verified = Globals.sharedPreferences.getString('selectedRoutineJson');
    debugPrint(
        ' Verified saved JSON: ${verified != null ? "EXISTS (${verified.length} chars)" : "NULL - SAVE FAILED!"}');

    // Clear the routine_cleared_in_session flag since we're now saving a new routine
    await Globals.sharedPreferences.remove('routine_cleared_in_session');
    // Reset the flag since we're selecting a new routine (not clearing)
    _routineClearedDuringSession.value = false;

    // Clear expiry dismissal flag for new routine
    await RoutineExpiryService.clearDismissal();

    if (!context.mounted) return;
    await safePop(context, true); // Return true to indicate routine was changed

    _saving.value = false;
    _savingId.value = null;
  }

  Future<bool> _maybeAutoSelectBeforeClose() async {
    if (allowWhenSelected) return false;

    final existingSelected =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selectedRoutineId') ??
            Globals.sharedPreferences.getInt('selected_routine_id');

    if ((existingSelected ?? 0) > 0) return false;

    _RoutineBundle? bundle;
    try {
      if (_future.value != null) {
        bundle = await _future.value!;
      } else {
        bundle = await _load();
      }
    } catch (_) {
      bundle = null;
    }
    if (bundle == null || bundle.routines.isEmpty) return false;

    final pool = bundle.routines;
    final idx = math.Random().nextInt(pool.length);
    final picked = pool[idx];

    final userEmail = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_id');
    if (userEmail != null && userEmail.isNotEmpty) {
      final service = UserService();
      const autoProgramDays = 30;
      try {
        await service.updateSelectedRoutine(
          userId: userEmail,
          routineId: picked.id,
          programDays: autoProgramDays,
        );
      } catch (_) {}
      final autoMap = Map<String, dynamic>.from(picked.toJson());
      autoMap.addAll(routineProgramDatesFromDays(autoProgramDays));
      autoMap['program_days'] = autoProgramDays;
      await Globals.sharedPreferences.setInt('selectedRoutineId', picked.id);
      await Globals.sharedPreferences.setInt('selected_routine', picked.id);
      await Globals.sharedPreferences.setInt('selected_routine_id', picked.id);
      await Globals.sharedPreferences
          .setString('selectedRoutineName', picked.name);
      await Globals.sharedPreferences
          .setString('selectedRoutineJson', jsonEncode(autoMap));
      await RoutineExpiryService.clearDismissal();
      return true;
    }

    return false;
  }

  Future<void> _handleClosePressed(BuildContext context) async {
    final changed = await _maybeAutoSelectBeforeClose();
    if (!context.mounted) return;
    // Clean up the flag before closing
    await Globals.sharedPreferences.remove('routine_cleared_in_session');
    // Return true if routine was cleared during session OR if auto-selected
    await safePop(context, _routineClearedDuringSession.value || changed);
  }

  @override
  Widget build(BuildContext context) {
    _ensureInit(context);
    final cs = Theme.of(context).colorScheme;
    final headerBase = HomeScreenTheme.routinePickerBackground(context);
    final pickerBg = HomeScreenTheme.routinePickerBackground(context);

    return Obx(() {
      if (_future.value == null) return const SizedBox.shrink();
      return WillPopScope(
        onWillPop: () async {
          final changed = await _maybeAutoSelectBeforeClose();
          // Clean up the flag before closing
          await Globals.sharedPreferences.remove('routine_cleared_in_session');
          // Ensure the result is propagated even on system back button
          if (context.mounted &&
              (_routineClearedDuringSession.value || changed)) {
            Navigator.of(context).pop(true);
            return false;
          }
          return true;
        },
        child: _wrapPickerChrome(
          context,
          fullPage: fullPage,
          child: ColoredBox(
            color: fullPage ? pickerBg : Colors.transparent,
            child: Column(
                        children: [
                          RoutineSelectHeader(
                            searchCtl: _searchCtl,
                            difficulty: _difficulty,
                            onDifficultyChanged: (v) => _difficulty.value = v,
                            onRefresh: _reload,
                            onClosePressed: () => _handleClosePressed(context),
                            allowedDays: _displayDays.toList(),
                            headerColor: headerBase,
                            flatChrome: fullPage,
                            hideCloseButton: fullPage,
                            relocateActionsToAppBar: fullPage,
                            bindOpenEditDays: bindOpenEditDays,
                          ),
                          Expanded(
                            child: FutureBuilder<_RoutineBundle>(
                              key: ValueKey(_future.value),
                              future: _future.value,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return SkeletonList(cs: cs);
                                }
                                if (snapshot.hasError) {
                                  return ErrorView(
                                    message:
                                        'Could not load routines.\nTap retry to try again.',
                                    onRetry: _reload,
                                  );
                                }
                                if (!snapshot.hasData) {
                                  return ErrorView(
                                    message:
                                        'Empty response.\nTap retry to try again.',
                                    onRetry: _reload,
                                  );
                                }

                                final bundle = snapshot.data!;
                                if (bundle.routines.isEmpty) {
                                  return const EmptyView(
                                    message: 'There is no routine.',
                                  );
                                }

                                return DefaultTabController(
                                  length: 2,
                                  child: Column(
                                    children: [
                                      TabBar(
                                        labelStyle: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                        unselectedLabelStyle:
                                            GoogleFonts.poppins(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14,
                                        ),
                                        indicatorColor: AppColors.primaryColor,
                                        labelColor: AppColors.primaryColor,
                                        unselectedLabelColor: cs.onSurface
                                            .withValues(alpha: 0.55),
                                        tabs: const [
                                          Tab(text: 'Basic routines'),
                                          Tab(text: 'My custom'),
                                        ],
                                      ),
                                      Expanded(
                                        child: Obx(() {
                                          final filtered =
                                              bundle.routines.where((r) {
                                            final matchesQuery =
                                                _query.value.isEmpty ||
                                                    r.name
                                                        .toLowerCase()
                                                        .contains(_query.value);
                                            final matchesDiff =
                                                _difficulty.value == null ||
                                                    _matchesDifficulty(
                                                        r.difficulty,
                                                        _difficulty.value!);
                                            return matchesQuery && matchesDiff;
                                          }).toList();

                                          final basic = filtered
                                              .where((r) =>
                                                  !_isCustomRoutine(r))
                                              .toList();
                                          final custom = filtered
                                              .where(_isCustomRoutine)
                                              .toList();

                                          if (basic.isEmpty && custom.isEmpty) {
                                            return EmptyView(
                                              message:
                                                  'No routines match the current filters.',
                                              onClearSearch:
                                                  _query.value.isNotEmpty
                                                      ? () => _searchCtl.clear()
                                                      : null,
                                            );
                                          }

                                          return TabBarView(
                                            children: [
                                              _buildRoutineTabList(
                                                context: context,
                                                bundle: bundle,
                                                routines: basic,
                                                customTab: false,
                                              ),
                                              _buildRoutineTabList(
                                                context: context,
                                                bundle: bundle,
                                                routines: custom,
                                                customTab: true,
                                              ),
                                            ],
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
            ),
          ),
        ),
      );
    });
  }

  Widget _wrapPickerChrome(
    BuildContext context, {
    required bool fullPage,
    required Widget child,
  }) {
  if (fullPage) {
    return child;
  }

  return TweenAnimationBuilder<double>(
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutQuart,
    tween: Tween(begin: 0.0, end: 1.0),
    builder: (context, animValue, animatedChild) {
      return Transform.translate(
        offset: Offset(0, 30 * (1 - animValue)),
        child: Transform.scale(
          scale: 0.92 + (0.08 * animValue),
          child: Opacity(
            opacity: animValue,
            child: animatedChild,
          ),
        ),
      );
    },
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22.0),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight = MediaQuery.of(context).size.height;
            final maxHeight = (availableHeight - 120).clamp(400.0, 880.0);
            return Container(
              constraints: BoxConstraints(
                maxWidth: 820,
                maxHeight: maxHeight,
              ),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 50),
              padding: EdgeInsets.zero,
              decoration: BoxDecoration(
                color: HomeScreenTheme.cardSurface(context)
                    .withValues(alpha: 0.98),
                borderRadius: BorderRadius.circular(22.0),
                border: Border.all(
                    color: HomeScreenTheme.border(context), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.10),
                    blurRadius: 22,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: child,
            );
          },
        ),
      ),
    ),
  );
  }
}

class SkeletonList extends StatelessWidget {
  final ColorScheme cs;
  const SkeletonList({super.key, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: cs.surfaceContainerHighest.withValues(alpha: 0.65),
      highlightColor: cs.surfaceContainerHigh.withValues(alpha: 0.9),
      period: const Duration(milliseconds: 1400),
      child: GridView.builder(
        primary: false,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        itemCount: 6,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.8,
        ),
        itemBuilder: (_, index) {
          return TweenAnimationBuilder<double>(
            key: ValueKey('skeleton-$index'),
            duration: Duration(milliseconds: 350 + (index * 60)),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, animValue, child) {
              return Transform.translate(
                offset: Offset(0, 15 * (1 - animValue)),
                child: Opacity(
                  opacity: animValue,
                  child: child,
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 80,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 32,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - animValue)),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  color: AppColors.red, size: 40),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final String message;
  final VoidCallback? onClearSearch;

  const EmptyView({super.key, required this.message, this.onClearSearch});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - animValue)),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.self_improvement_rounded,
                  color: cs.onSurfaceVariant, size: 40),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (onClearSearch != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onClearSearch,
                    style: AppButtonTheme.sheetCancelStyle(
                      Theme.of(context).brightness,
                    ),
                    icon: const Icon(Icons.clear_rounded, size: 20),
                    label: const Text('Clear search'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineBundle {
  final List<YogaRoutine> routines;
  final Map<int, YogaPose> poseMap;
  final Map<int, Map<String, dynamic>> rawByRoutineId;

  const _RoutineBundle({
    required this.routines,
    required this.poseMap,
    this.rawByRoutineId = const {},
  });
}
