// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../../styles/themes/app_colors.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../service/yoga_category_service.dart';
import '../widgets/yoga_models.dart';
import '../widgets/select_routine_dialog.dart';

class YogaSelectionController extends GetxController
    with GetTickerProviderStateMixin {
  late final YogaCategoryService _service;
  final DateFormat _df = DateFormat('yyyy-MM-dd');

  // Route parameters
  late int routineId;
  late String routineName;
  late String description;
  late DateTime startDate;
  late DateTime endDate;
  late List<SelectDaysEntity> selectedDays;
  late int? routineType;
  late String? routineDifficulty;
  late bool? isEdit;

  // Observable state
  final RxMap<int, DayPlan> plans = <int, DayPlan>{}.obs;
  final RxList<SelectDaysEntity> daysOrder = <SelectDaysEntity>[].obs;
  final RxInt currentIndex = 0.obs;
  final RxBool isProgrammaticJump = false.obs;
  final RxBool isDirty = false.obs;
  final RxBool canScrollLeft = false.obs;
  final RxBool canScrollRight = false.obs;
  final RxBool showTutorial = false.obs;
  final RxInt tutorialStep = 0.obs;

  // Controllers
  late TabController tabController;
  late PageController pageController;

  // Cache for yoga poses by category
  final Map<int, List<YogaPose>> categoryYogasCache = {};
  Future<List<YogaCategory>>? categoriesFuture;

  void initialize({
    required int routineId,
    required String routineName,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
    required List<SelectDaysEntity> selectedDays,
    required int? routineType,
    required String? routineDifficulty,
    required bool? isEdit,
  }) {
    _service = Get.find<YogaCategoryService>();

    this.routineId = routineId;
    this.routineName = routineName;
    this.description = description;
    this.startDate = startDate;
    this.endDate = endDate;
    this.selectedDays = selectedDays;
    this.routineType = routineType;
    this.routineDifficulty = routineDifficulty;
    this.isEdit = isEdit;

    daysOrder.value = selectedDays.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    plans.value = {for (final d in daysOrder) d.id: DayPlan(day: d)};

    tabController = TabController(length: daysOrder.length, vsync: this);
    pageController = PageController();
    categoriesFuture = fetchCategories();

    loadSavedRoutine();
    checkTutorial();
  }

  void checkTutorial() {
    final hasSeenTutorial =
        Globals.sharedPreferences.getBool('seen_yoga_selection_tutorial') ??
            false;
    if (!hasSeenTutorial) {
      showTutorial.value = true;
    }
    updateScrollIndicators();
  }

  void markDirty() {
    if (!isDirty.value) isDirty.value = true;
  }

  void updateScrollIndicators() {
    if (daysOrder.length > 1) {
      canScrollLeft.value = currentIndex.value > 0;
      canScrollRight.value = currentIndex.value < daysOrder.length - 1;
    }
  }

  Future<List<YogaCategory>> fetchCategories() async {
    final result = await _service.fetchCategoriesWithYogas();
    categoryYogasCache.addAll(result.cache);
    return result.categories;
  }

  Future<List<YogaPose>> fetchYogasByCategory(int categoryId) async {
    return categoryYogasCache[categoryId] ?? [];
  }

  void jumpTo(int newIndex) {
    if (newIndex == currentIndex.value) return;
    currentIndex.value = newIndex;
    isProgrammaticJump.value = true;
    tabController.animateTo(newIndex);
    pageController
        .animateToPage(
          newIndex,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeInOut,
        )
        .whenComplete(() => isProgrammaticJump.value = false);
  }

  void onTabTapped(int tappedIndex) {
    if (isProgrammaticJump.value) return;
    jumpTo(tappedIndex);
    updateScrollIndicators();
  }

  void onPageChanged(int page) {
    if (isProgrammaticJump.value) return;
    jumpTo(page);
    updateScrollIndicators();
  }

  void nextTutorialStep() {
    if (tutorialStep.value < 5) {
      tutorialStep.value++;
    } else {
      closeTutorial();
    }
  }

  void previousTutorialStep() {
    if (tutorialStep.value > 0) {
      tutorialStep.value--;
    }
  }

  void closeTutorial() {
    showTutorial.value = false;
    Globals.sharedPreferences.setBool('seen_yoga_selection_tutorial', true);
  }

  void resetTutorial() {
    Globals.sharedPreferences.setBool('seen_yoga_selection_tutorial', false);
    showTutorial.value = true;
    tutorialStep.value = 0;
  }

  // ==================== Day Management ====================

  List<SelectDaysEntity> getAvailableDays() {
    final allDays = [
      const SelectDaysEntity(id: 1, dayName: 'Monday', shortName: 'Mon'),
      const SelectDaysEntity(id: 2, dayName: 'Tuesday', shortName: 'Tue'),
      const SelectDaysEntity(id: 3, dayName: 'Wednesday', shortName: 'Wed'),
      const SelectDaysEntity(id: 4, dayName: 'Thursday', shortName: 'Thu'),
      const SelectDaysEntity(id: 5, dayName: 'Friday', shortName: 'Fri'),
      const SelectDaysEntity(id: 6, dayName: 'Saturday', shortName: 'Sat'),
      const SelectDaysEntity(id: 7, dayName: 'Sunday', shortName: 'Sun'),
    ];

    return allDays
        .where((d) => !daysOrder.any((existing) => existing.id == d.id))
        .toList();
  }

  void addNewDays(List<SelectDaysEntity> newDays) {
    daysOrder.addAll(newDays);
    daysOrder.sort((a, b) => a.id.compareTo(b.id));

    for (final day in newDays) {
      plans[day.id] = DayPlan(day: day);
    }

    final firstNewDayId = newDays.first.id;
    final newDayIndex = daysOrder.indexWhere((d) => d.id == firstNewDayId);
    final targetIndex = newDayIndex >= 0 ? newDayIndex : 0;

    tabController.dispose();
    pageController.dispose();

    tabController = TabController(
        length: daysOrder.length, vsync: this, initialIndex: targetIndex);
    pageController = PageController(initialPage: targetIndex);
    currentIndex.value = targetIndex;

    Future.delayed(const Duration(milliseconds: 50), () {
      if (pageController.hasClients) {
        pageController.jumpToPage(targetIndex);
        tabController.animateTo(targetIndex);
      }
    });
  }

  Future<bool> removeDay(BuildContext context, SelectDaysEntity day) async {
    if (daysOrder.length <= 1) {
      FlashSnackbar.show(
        context,
        message: 'At least one day is required for a routine',
        messageType: MessageType.warning,
      );
      return false;
    }

    final hasYogas = plans[day.id]?.items.isNotEmpty ?? false;
    if (hasYogas) {
      return true; // Signal that confirmation is needed
    }

    return performRemoveDay(day);
  }

  bool performRemoveDay(SelectDaysEntity day) {
    daysOrder.remove(day);
    plans.remove(day.id);
    markDirty();

    final oldIndex = currentIndex.value;
    tabController.dispose();
    pageController.dispose();

    tabController = TabController(length: daysOrder.length, vsync: this);
    final safeIndex =
        oldIndex >= daysOrder.length ? daysOrder.length - 1 : oldIndex;
    pageController = PageController(initialPage: safeIndex);
    currentIndex.value = safeIndex;

    return true;
  }

  // ==================== Data Loading & Mapping ====================

  Future<void> loadSavedRoutine() async {
    final raw = Globals.sharedPreferences.getString("data");
    if (raw == null || raw.isEmpty) return;

    dynamic decoded;
    try {
      decoded = json.decode(raw);
    } catch (_) {
      return;
    }

    if (decoded is! Map<String, dynamic>) return;

    final metadata = decoded["yoga_metadata"];
    if (metadata == null || metadata is! Map<String, dynamic>) return;

    if (isEdit ?? false) {
      mapOldDaysToNewDays(metadata);
    } else {
      for (int i = 0; i < daysOrder.length; i++) {
        final d = daysOrder[i];
        final key = "day ${i + 1}";
        final list = metadata[key];
        if (list == null || list is! List) continue;

        plans[d.id]!.items.clear();
        for (final poseJson in list) {
          if (poseJson is! Map<String, dynamic>) continue;
          final yogaData = poseJson["yoga"];
          final poseId = poseJson["yoga_id"] ?? yogaData?["id"];
          final catId = poseJson["category_id"] ?? yogaData?["category_id"];
          final poseTitle = yogaData?["title"] ?? "";
          final poseImage = yogaData?["imagePath"] ?? "";

          plans[d.id]!.items.add(
                DayPoseItem(
                  pose: YogaPose(
                    id: poseId,
                    title: poseTitle,
                    categoryId: catId,
                    imagePath: poseImage,
                  ),
                  sets: poseJson["sets"],
                  seconds: poseJson["seconds"],
                ),
              );
        }
      }
    }

    isDirty.value = false;
    plans.refresh();
  }

  void mapOldDaysToNewDays(Map<String, dynamic> oldMetadata) {
    if (oldMetadata.isEmpty) return;

    final keys = oldMetadata.keys.toList();
    bool isOrdinalFormat = detectOrdinalFormat(keys);

    if (isOrdinalFormat) {
      mapOrdinalFormat(oldMetadata);
    } else {
      mapDoubledFormat(oldMetadata);
    }
  }

  bool detectOrdinalFormat(List<String> keys) {
    if (keys.isEmpty) return true;

    final numbers = <int>[];
    for (final key in keys) {
      final match = RegExp(r'day (\d+)').firstMatch(key);
      if (match != null) {
        final num = int.tryParse(match.group(1) ?? '');
        if (num != null) numbers.add(num);
      }
    }

    if (numbers.isEmpty) return true;
    numbers.sort();
    final maxNum = numbers.reduce((a, b) => a > b ? a : b);

    if (maxNum <= 7 && numbers.first == 1) return true;
    if (numbers.every((n) => n % 11 == 0)) return false;
    return true;
  }

  void mapOrdinalFormat(Map<String, dynamic> oldMetadata) {
    final raw = Globals.sharedPreferences.getString("data");
    List<int>? originalDaysList;

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = json.decode(raw);
        if (decoded is Map<String, dynamic>) {
          final daysList = decoded["days_list"] ?? decoded["daysList"];
          if (daysList is List) {
            originalDaysList = daysList
                .map((e) => int.tryParse('$e') ?? 0)
                .where((e) => e > 0)
                .toList();
          }
        }
      } catch (_) {}
    }

    final Map<int, int> weekdayToOldPosition = {};
    if (originalDaysList != null && originalDaysList.isNotEmpty) {
      for (int i = 0; i < originalDaysList.length; i++) {
        weekdayToOldPosition[originalDaysList[i]] = i + 1;
      }
    }

    for (int i = 0; i < daysOrder.length; i++) {
      final newDay = daysOrder[i];
      final weekdayId = newDay.id;
      final oldPosition = weekdayToOldPosition[weekdayId];

      if (oldPosition == null) {
        plans[newDay.id]!.items.clear();
        continue;
      }

      final key = 'day $oldPosition';
      final list = oldMetadata[key];

      if (list == null || list is! List) {
        debugPrint('No data for $key (${newDay.dayName})');
        plans[newDay.id]!.items.clear();
        continue;
      }

      plans[newDay.id]!.items.clear();

      for (final poseJson in list) {
        if (poseJson is! Map<String, dynamic>) continue;
        final yogaData = poseJson["yoga"];
        final poseId = poseJson["yoga_id"] ?? yogaData?["id"];
        final catId = poseJson["category_id"] ?? yogaData?["category_id"];
        final poseTitle = yogaData?["title"] ?? "";
        final poseImage = yogaData?["imagePath"] ?? "";

        plans[newDay.id]!.items.add(
              DayPoseItem(
                pose: YogaPose(
                  id: poseId,
                  title: poseTitle,
                  categoryId: catId,
                  imagePath: poseImage,
                ),
                sets: poseJson["sets"],
                seconds: poseJson["seconds"],
              ),
            );
      }
    }
  }

  void mapDoubledFormat(Map<String, dynamic> oldMetadata) {
    final List<int> oldDayIds = [];
    final Map<int, List<DayPoseItem>> oldDayData = {};

    for (final entry in oldMetadata.entries) {
      final match = RegExp(r'day (\d+)').firstMatch(entry.key);
      if (match == null) continue;

      final dayIdStr = match.group(1);
      final doubledDayId = int.tryParse(dayIdStr ?? '');
      if (doubledDayId == null) continue;

      final dayId = doubledDayId ~/ 11;
      final list = entry.value;
      if (list is! List) continue;

      final items = <DayPoseItem>[];
      for (final poseJson in list) {
        if (poseJson is! Map<String, dynamic>) continue;
        final yogaData = poseJson["yoga"];
        final poseId = poseJson["yoga_id"] ?? yogaData?["id"];
        final catId = poseJson["category_id"] ?? yogaData?["category_id"];
        final poseTitle = yogaData?["title"] ?? "";
        final poseImage = yogaData?["imagePath"] ?? "";

        items.add(
          DayPoseItem(
            pose: YogaPose(
              id: poseId,
              title: poseTitle,
              categoryId: catId,
              imagePath: poseImage,
            ),
            sets: poseJson["sets"],
            seconds: poseJson["seconds"],
          ),
        );
      }

      oldDayIds.add(dayId);
      oldDayData[dayId] = items;
    }

    oldDayIds.sort();
    final Set<int> mappedOldDays = {};

    for (final newDay in daysOrder) {
      if (oldDayData.containsKey(newDay.id)) {
        plans[newDay.id]!.items.clear();
        plans[newDay.id]!.items.addAll(oldDayData[newDay.id]!);
        mappedOldDays.add(newDay.id);
      }
    }

    final unmappedOldDays =
        oldDayIds.where((id) => !mappedOldDays.contains(id)).toList();
    int unmappedIndex = 0;

    for (int i = 0; i < daysOrder.length; i++) {
      final newDay = daysOrder[i];
      if (oldDayData.containsKey(newDay.id)) continue;

      if (unmappedIndex < unmappedOldDays.length) {
        final oldDayId = unmappedOldDays[unmappedIndex];
        plans[newDay.id]!.items.clear();
        plans[newDay.id]!.items.addAll(oldDayData[oldDayId]!);

        unmappedIndex++;
      } else {}
    }
  }

  // ==================== Save & Server Operations ====================

  List<int> buildSelectedDayIdsPayload() {
    return daysOrder.map((d) => d.id).toList();
  }

  List<int> getActualDayIds() {
    return daysOrder.map((d) => d.id).toList();
  }

  Map<String, List<Map<String, dynamic>>> buildYogaMetadataPayload() {
    final Map<String, List<Map<String, dynamic>>> meta = {};

    for (int i = 0; i < daysOrder.length; i++) {
      final d = daysOrder[i];
      final items = plans[d.id]!.items;

      meta['day ${i + 1}'] = items.map((e) {
        final sets = int.tryParse(e.setsCtrl.text) ?? e.sets;
        final secs = int.tryParse(e.secsCtrl.text) ?? e.seconds;
        return {
          "sets": sets,
          "seconds": secs,
          "yoga_id": e.pose.id,
          "category_id": e.pose.categoryId,
        };
      }).toList();
    }
    return meta;
  }

  Future<void> saveDaysToPrefs(List<int> days) async {
    final strings = days.map((e) => e.toString()).toList();
    await Globals.sharedPreferences.setStringList('day_list', strings);
    await Globals.sharedPreferences
        .setString('day_list_json', jsonEncode(days));
  }

  Future<bool> replaceDayListOnServer(List<int> days) async {
    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    return await _service.updateUserDayList(userId: userId, days: days);
  }

  Future<void> setSelectedRoutineOnServer(
      {required String userId, required int routineId}) async {
    await _service.setSelectedRoutine(userId: userId, routineId: routineId);
  }

  Future<void> markRoutineSelectedLocally({
    required int id,
    required String name,
    required Map<String, dynamic> routineJson,
  }) async {
    await Globals.sharedPreferences.setInt('selectedRoutineId', id);
    await Globals.sharedPreferences.setInt('selected_routine', id);
    await Globals.sharedPreferences.setInt('selected_routine_id', id);
    await Globals.sharedPreferences.setString('selectedRoutineName', name);
    await Globals.sharedPreferences
        .setString('selectedRoutineJson', jsonEncode(routineJson));
  }

  bool areDaysEqual(List<int> days1, List<int> days2) {
    if (days1.length != days2.length) return false;
    final sorted1 = List<int>.from(days1)..sort();
    final sorted2 = List<int>.from(days2)..sort();
    for (int i = 0; i < sorted1.length; i++) {
      if (sorted1[i] != sorted2[i]) return false;
    }
    return true;
  }

  Future<void> _handleNewRoutineCreated({
    required BuildContext context,
    required int savedId,
    required String savedName,
    required Map<String, dynamic> savedJson,
    required List<int> actualDayIds,
  }) async {
    final currentUserId = Globals.sharedPreferences.getString('user_id') ?? '';

    // Check if there's an existing selected routine
    final selectedRoutineId =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selected_routine_id');
    final selectedRoutineName =
        Globals.sharedPreferences.getString('selectedRoutineName') ??
            'Current Routine';

    final hasSelectedRoutine = selectedRoutineId != null;

    // Check if days changed
    final oldDaysList =
        Globals.sharedPreferences.getStringList('day_list') ?? [];
    final oldDays = oldDaysList
        .map((e) => int.tryParse(e) ?? 0)
        .where((e) => e > 0)
        .toList();
    final newDays = actualDayIds;
    final daysChanged = !areDaysEqual(oldDays, newDays);

    // Show dialog to user
    final shouldSelectNew = await Get.dialog<bool>(
      WillPopScope(
        onWillPop: () async => false,
        child: SelectRoutineDialog(
          hasSelectedRoutine: hasSelectedRoutine,
          selectedRoutineName: selectedRoutineName,
          daysChanged: daysChanged,
          oldDays: oldDays,
          newDays: newDays,
        ),
      ),
      barrierDismissible: false,
    );

    if (shouldSelectNew == true) {
      // User wants to set this as active routine

      Get.dialog(
        const Center(
            child: CircularProgressIndicator(color: AppColors.primaryColor)),
        barrierDismissible: false,
      );

      await saveDaysToPrefs(actualDayIds);
      final daySyncOk = await replaceDayListOnServer(actualDayIds);
      if (!daySyncOk) {
        FlashSnackbar.show(
          context,
          message: 'Could not sync day preference to server now.',
          messageType: MessageType.warning,
        );
      }

      if (currentUserId.isNotEmpty && savedId > 0) {
        await setSelectedRoutineOnServer(
          userId: currentUserId,
          routineId: savedId,
        );
      }

      await markRoutineSelectedLocally(
        id: savedId,
        name: savedName,
        routineJson: savedJson,
      );

      await Globals.sharedPreferences.remove('selectedRoutineLevel');
      await Globals.sharedPreferences.setBool('force_routine_reload', true);

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      Get.until((route) => route.isFirst);
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      context.go('/yoga-home?tab=0&reload=$timestamp');
    } else if (shouldSelectNew == false) {
      // User chose to save for later
      FlashSnackbar.show(
        context,
        message: 'Routine saved! You can activate it anytime from My Routines.',
        messageType: MessageType.success,
        duration: 3,
      );
      Get.until((route) => route.isFirst);
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      context.go('/yoga-home?tab=3&reload=$timestamp');
    } else {
      // User cancelled

      Get.until((route) => route.isFirst);
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      context.go('/yoga-home?tab=3&reload=$timestamp');
    }
  }

  Future<void> saveRoutine(BuildContext context) async {
    // Validate empty days
    final emptyDays = <String>[];
    for (final d in daysOrder) {
      if (plans[d.id]!.items.isEmpty) {
        emptyDays.add(d.dayName);
      }
    }

    if (emptyDays.isNotEmpty) {
      final daysList = emptyDays.length == 1
          ? emptyDays.first
          : emptyDays.length == 2
              ? '${emptyDays[0]} and ${emptyDays[1]}'
              : '${emptyDays.sublist(0, emptyDays.length - 1).join(', ')}, and ${emptyDays.last}';

      FlashSnackbar.show(
        context,
        message:
            'Please add yoga poses for $daysList or remove ${emptyDays.length == 1 ? 'this day' : 'these days'} from your selection',
        messageType: MessageType.warning,
        duration: 4,
      );
      return;
    }

    // Validate sets and seconds
    final allItems = plans.values.expand((p) => p.items).toList();
    for (final it in allItems) {
      final sets = int.tryParse(it.setsCtrl.text) ?? 0;
      final secs = int.tryParse(it.secsCtrl.text) ?? 0;
      if (sets < 1 || sets > 99 || secs < 5 || secs > 600) {
        FlashSnackbar.show(
          context,
          message: 'Sets: 1–99, Seconds: 5–600 for each pose',
          messageType: MessageType.warning,
        );
        return;
      }
    }

    final isTrainerMode =
        (Globals.sharedPreferences.getBool('isTrainerLoggedIn') ?? false) ||
            ((Globals.sharedPreferences.getString('trainer_access_token') ?? '')
                .isNotEmpty);
    final createdByEmail = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_email') ??
        Globals.sharedPreferences.getString('userEmail');

    if (!isTrainerMode && (createdByEmail == null || createdByEmail.isEmpty)) {
      FlashSnackbar.show(
        context,
        message: 'User email not found. Please log in again.',
        messageType: MessageType.error,
      );
      return;
    }

    final selectedIds = buildSelectedDayIdsPayload();
    final actualDayIds = getActualDayIds();
    final yogaMeta = buildYogaMetadataPayload();

    if (selectedIds.isEmpty) {
      FlashSnackbar.show(
        context,
        message: 'Please select at least one day',
        messageType: MessageType.warning,
      );
      return;
    }

    final basePayload = {
      "routine_yoga_name": routineName,
      "description": description,
      "routine_type": routineType,
      "difficulty_level": routineDifficulty,
      "activity_type": "custom",
      "day_preference": "selected",
      "days_list": selectedIds,
      "yoga_metadata": yogaMeta,
      "start_Date": _df.format(startDate),
      "end_date": _df.format(endDate),
      "status": "active",
      "created_by": createdByEmail ?? '',
    };

    final bool isUpdate = (isEdit ?? false) && (routineId > 0);

    // Check for day changes in active routine
    if (isUpdate) {
      final currentSelectedId =
          Globals.sharedPreferences.getInt('selected_routine') ??
              Globals.sharedPreferences.getInt('selected_routine_id');

      if (currentSelectedId == routineId) {
        final oldDaysList =
            Globals.sharedPreferences.getStringList('day_list') ?? [];
        final oldDays = oldDaysList
            .map((e) => int.tryParse(e) ?? 0)
            .where((e) => e > 0)
            .toList();
        final newDays = actualDayIds;
        final daysChanged = !areDaysEqual(oldDays, newDays);

        if (daysChanged) {
          return; // Signal to show dialog in view
        }
      }
    }

    // Show loading
    Get.dialog(
      const Center(
          child: CircularProgressIndicator(color: AppColors.primaryColor)),
      barrierDismissible: false,
    );

    try {
      Map<String, dynamic> savedJson = {};

      if (isUpdate) {
        savedJson = await _service.updateRoutine(
          routineId: routineId,
          routineName: routineName,
          description: description,
          routineType: routineType,
          difficultyLevel: routineDifficulty,
          daysList: selectedIds,
          yogaMetadata: yogaMeta,
          startDate: _df.format(startDate),
          endDate: _df.format(endDate),
          createdBy: createdByEmail ?? '',
        );
      } else {
        savedJson = await _service.createRoutine(
          routineName: routineName,
          description: description,
          routineType: routineType,
          difficultyLevel: routineDifficulty,
          daysList: selectedIds,
          yogaMetadata: yogaMeta,
          startDate: _df.format(startDate),
          endDate: _df.format(endDate),
          createdBy: createdByEmail ?? '',
        );
      }

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
      }

      final int savedId = () {
        final v = savedJson['routine_yoga_id'] ??
            savedJson['id'] ??
            savedJson['routine_id'] ??
            (isUpdate ? routineId : null);
        final int? asInt = v is int ? v : int.tryParse('${v ?? ''}');
        return asInt ?? 0;
      }();

      final String savedName = () {
        final names = [
          savedJson['routine_yoga_name'],
          savedJson['name'],
          savedJson['routine_name'],
          routineName,
        ];
        for (final n in names) {
          if (n is String && n.trim().isNotEmpty) return n;
        }
        return 'Routine';
      }();

      isDirty.value = false;

      FlashSnackbar.show(
        context,
        message: isUpdate
            ? 'Routine updated successfully!'
            : 'Routine created successfully!',
        messageType: MessageType.success,
        duration: 2,
      );

      await Globals.sharedPreferences.remove("data");
      await Globals.sharedPreferences.remove("isEdit");

      if (!context.mounted) return;

      if (isUpdate) {
        final currentSelectedId =
            Globals.sharedPreferences.getInt('selected_routine') ??
                Globals.sharedPreferences.getInt('selected_routine_id');

        if (currentSelectedId == savedId) {
          Get.dialog(
            const Center(
            child: CircularProgressIndicator(color: AppColors.primaryColor)),
            barrierDismissible: false,
          );

          await saveDaysToPrefs(actualDayIds);
          final daySyncOk = await replaceDayListOnServer(actualDayIds);
          if (!daySyncOk) {
            FlashSnackbar.show(
              context,
              message: 'Could not sync day preference to server now.',
              messageType: MessageType.warning,
            );
          }

          await markRoutineSelectedLocally(
            id: savedId,
            name: savedName,
            routineJson: savedJson.isNotEmpty ? savedJson : basePayload,
          );

          await Globals.sharedPreferences.setBool('force_routine_reload', true);

          if (context.mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }

          Get.until((route) => route.isFirst);
          final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
          context.go('/yoga-home?tab=0&reload=$timestamp');
          return;
        }

        Get.until((route) => route.isFirst);
        final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        context.go('/yoga-home?tab=3&reload=$timestamp');
      } else {
        // For new routines, show dialog to select as active or save for later
        await _handleNewRoutineCreated(
          context: context,
          savedId: savedId,
          savedName: savedName,
          savedJson: savedJson.isNotEmpty ? savedJson : basePayload,
          actualDayIds: actualDayIds,
        );
      }
    } catch (e) {
      debugPrint('Error saving routine: $e');
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
      }
      FlashSnackbar.show(
        context,
        message: 'Something went wrong while saving',
        messageType: MessageType.error,
      );
    }
  }

  int getTotalSelected() {
    return plans.values.fold<int>(0, (sum, p) => sum + p.items.length);
  }

  @override
  void onClose() {
    tabController.dispose();
    pageController.dispose();
    super.onClose();
  }
}
