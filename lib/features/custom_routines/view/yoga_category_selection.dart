// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../../styles/themes/app_colors.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import 'create_routine_page.dart';
import '../../trainer_portal/service/trainer_portal_service.dart';
import '../helpers/custom_routine_theme.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../home_screen/service/routine_service.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../home_screen/view/helpers/home_screen_utils.dart';
import '../widgets/yoga_models.dart';
import '../widgets/bottom_bar_widget.dart';
import '../widgets/day_section_widget.dart';
import '../widgets/category_pose_picker_widget.dart';
import '../widgets/copy_day_yoga_suggestion_dialog.dart';

// ignore: must_be_immutable
class YogaCategorySelectionPage extends StatelessWidget {
  YogaCategorySelectionPage(
      {super.key,
      required this.routineId,
      required this.routineName,
      required this.description,
      required this.startDate,
      required this.endDate,
      required this.selectedDays,
      required this.routineType,
      required this.routineDifficulty,
      required this.isEdit,
      this.trainerMemberUserId});

  final int routineId;
  final String routineName;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final List<SelectDaysEntity> selectedDays;
  final int? routineType;
  final String? routineDifficulty;
  final bool? isEdit;
  /// When set, saving creates the routine via trainer auth and assigns it to this member.
  final String? trainerMemberUserId;
  final RxInt _refreshTick = 0.obs;
  bool _initialized = false;
  BuildContext? _context;
  BuildContext get context => _context!;
  bool get mounted => true;
  YogaCategorySelectionPage get widget => this;
  void setState(VoidCallback fn) {
    fn();
    _refreshTick.value++;
  }
  final DateFormat _df = DateFormat('yyyy-MM-dd');
  // Removed manual TokenStorage - will use APIClient with auth interceptor for automatic token handling

  late final Map<int, DayPlan> _plans;
  late final List<SelectDaysEntity> _daysOrder;

  late TabController _tabCtrl;
  late PageController _pageCtrl;

  int _index = 0;
  bool _isProgrammaticJump = false;

  Future<List<YogaCategory>>? _categoriesFuture;

  // Cache for yoga poses by category (loaded from single API call)
  final Map<int, List<YogaPose>> _categoryYogasCache = {};

  int? _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse('${value ?? ''}');
  }

  String _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  YogaPose? _lookupPoseFromCache(int? poseId, int? categoryId) {
    if (poseId == null) return null;
    if (categoryId != null) {
      final inCategory = _categoryYogasCache[categoryId];
      if (inCategory != null) {
        for (final pose in inCategory) {
          if (_asInt(pose.id) == poseId) return pose;
        }
      }
    }
    for (final poses in _categoryYogasCache.values) {
      for (final pose in poses) {
        if (_asInt(pose.id) == poseId) return pose;
      }
    }
    return null;
  }

  DayPoseItem? _itemFromPoseJson(Map<String, dynamic> poseJson) {
    final dynamic yogaData = poseJson["yoga"] ?? poseJson["yoga_detail"];
    final int? poseId = _asInt(poseJson["yoga_id"] ?? yogaData?["id"]);
    final int? catId = _asInt(poseJson["category_id"] ?? yogaData?["category_id"]);
    final YogaPose? cachedPose = _lookupPoseFromCache(poseId, catId);

    final String poseTitle = _firstNonEmpty([
      yogaData?["title"],
      yogaData?["name"],
      poseJson["yoga_name"],
      poseJson["title"],
      cachedPose?.title,
    ]);
    final String poseImage = _firstNonEmpty([
      yogaData?["imagePath"],
      yogaData?["image_path"],
      yogaData?["image"],
      poseJson["imagePath"],
      poseJson["image_path"],
      poseJson["image"],
      cachedPose?.imagePath,
    ]);

    if (poseId == null) return null;

    return DayPoseItem(
      pose: YogaPose(
        id: poseId,
        title: poseTitle,
        categoryId: catId ?? cachedPose?.categoryId ?? 0,
        imagePath: poseImage,
      ),
      sets: poseJson["sets"],
      seconds: poseJson["seconds"],
    );
  }

  bool _isDirty = false;
  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  // Tutorial keys
  final GlobalKey _addDaysButtonKey = GlobalKey();
  final GlobalKey _tabsKey = GlobalKey();
  final GlobalKey _addYogaButtonKey = GlobalKey();
  final GlobalKey _removeDayButtonKey = GlobalKey();
  final GlobalKey _previewButtonKey = GlobalKey();
  final GlobalKey _saveButtonKey = GlobalKey();
  bool _showTutorial = false;
  int _tutorialStep = 0;
  final Set<int> _copyPromptShownForDayIds = {};

  void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    _daysOrder = widget.selectedDays.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    _plans = {for (final d in _daysOrder) d.id: DayPlan(day: d)};

    _tabCtrl = TabController(
        length: _daysOrder.length, vsync: const _StaticTickerProvider());
    _pageCtrl = PageController();
    _categoriesFuture = _fetchCategories();
    _categoriesFuture!.then((_) async {
      await _loadSavedRoutine();
      if (mounted) setState(() {});
    }).catchError((Object _) {
      // Handled when opening the pose picker or on retry.
    });

    // Show tutorial on first visit
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final hasSeenTutorial =
          Globals.sharedPreferences.getBool('seen_yoga_selection_tutorial') ??
              false;
      if (!hasSeenTutorial && mounted) {
        setState(() => _showTutorial = true);
      }
      _updateScrollIndicators();
    });
  }

  void _updateScrollIndicators() {
    // Update arrow visibility based on current tab position
    if (mounted && _daysOrder.length > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _canScrollLeft = _index > 0;
            _canScrollRight = _index < _daysOrder.length - 1;
          });
        }
      });
    }
  }

  void _mapOldDaysToNewDays(Map<String, dynamic> oldMetadata) {
    if (oldMetadata.isEmpty) return;

    // Detect if using new ordinal format (day 1, day 2, day 3) or old doubled format (day 11, day 22)
    final keys = oldMetadata.keys.toList();
    bool isOrdinalFormat = _detectOrdinalFormat(keys);

    if (isOrdinalFormat) {
      // NEW FORMAT: day 1, day 2, day 3 (ordinal positions)
      _mapOrdinalFormat(oldMetadata);
    } else {
      // OLD FORMAT: day 11, day 22, day 55 (doubled IDs)
      _mapDoubledFormat(oldMetadata);
    }
  }

  /// Detect if metadata uses new ordinal format (day 1, day 2, day 3)
  bool _detectOrdinalFormat(List<String> keys) {
    if (keys.isEmpty) return true;

    // Extract all numbers from keys
    final numbers = <int>[];
    for (final key in keys) {
      final match = RegExp(r'day (\d+)').firstMatch(key);
      if (match != null) {
        final num = int.tryParse(match.group(1) ?? '');
        if (num != null) numbers.add(num);
      }
    }

    if (numbers.isEmpty) return true;

    // If all numbers are small (1-7 range) and sequential, it's ordinal format
    // If numbers are large and divisible by 11, it's doubled format
    numbers.sort();
    final maxNum = numbers.reduce((a, b) => a > b ? a : b);

    // If max number <= 7 and starts from 1, it's ordinal format
    if (maxNum <= 7 && numbers.first == 1) {
      return true;
    }

    // If numbers are divisible by 11 (like 11, 22, 33), it's old doubled format
    if (numbers.every((n) => n % 11 == 0)) {
      return false;
    }

    // Default to ordinal for ambiguous cases
    return true;
  }

  /// Map new ordinal format: day 1→position 0, day 2→position 1, etc.
  /// When editing: only load yogas for days that existed in the original routine
  void _mapOrdinalFormat(Map<String, dynamic> oldMetadata) {
    // Get the original days_list to know which days had data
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

    // Map old metadata positions to weekday IDs using originalDaysList
    // Example: originalDaysList=[2,7] means day 1→Tuesday, day 2→Sunday
    final Map<int, int> weekdayToOldPosition = {};
    if (originalDaysList != null && originalDaysList.isNotEmpty) {
      for (int i = 0; i < originalDaysList.length; i++) {
        weekdayToOldPosition[originalDaysList[i]] = i + 1; // day 1, day 2, etc.
      }
    }

    // Load yogas only for days that existed in the original routine
    for (int i = 0; i < _daysOrder.length; i++) {
      final newDay = _daysOrder[i];
      final weekdayId = newDay.id;

      // Check if this weekday existed in the original routine
      final oldPosition = weekdayToOldPosition[weekdayId];

      if (oldPosition == null) {
        // This is a NEW day (not in original routine) - leave it empty

        _plans[newDay.id]!.items.clear();
        continue;
      }

      // This day existed in the original routine - load its data
      final key = 'day $oldPosition';
      final list = oldMetadata[key];

      if (list == null || list is! List) {
        _plans[newDay.id]!.items.clear();
        continue;
      }

      _plans[newDay.id]!.items.clear();

      for (final poseJson in list) {
        if (poseJson is! Map<String, dynamic>) continue;
        final item = _itemFromPoseJson(poseJson);
        if (item != null) _plans[newDay.id]!.items.add(item);
      }
    }
  }

  /// Map old doubled format: day 11→dayId 1, day 22→dayId 2, etc.
  void _mapDoubledFormat(Map<String, dynamic> oldMetadata) {
    // Extract old day IDs and their data in order
    final List<int> oldDayIds = [];
    final Map<int, List<DayPoseItem>> oldDayData = {};

    for (final entry in oldMetadata.entries) {
      // Key format: "day 11" or "day 22" etc (doubled day ID)
      final match = RegExp(r'day (\d+)').firstMatch(entry.key);
      if (match == null) continue;

      final dayIdStr = match.group(1);
      final doubledDayId = int.tryParse(dayIdStr ?? '');
      if (doubledDayId == null) continue;

      // Extract actual day ID: "day 55" → 55 / 11 = 5 (Friday)
      final dayId = doubledDayId ~/ 11;

      final list = entry.value;
      if (list is! List) continue;

      final items = <DayPoseItem>[];
      for (final poseJson in list) {
        if (poseJson is! Map<String, dynamic>) continue;
        final item = _itemFromPoseJson(poseJson);
        if (item != null) items.add(item);
      }

      oldDayIds.add(dayId);
      oldDayData[dayId] = items;
    }

    // Sort old day IDs to maintain order
    oldDayIds.sort();

    // Step 1: Handle overlapping days (ID-based mapping)
    final Set<int> mappedOldDays = {};
    for (final newDay in _daysOrder) {
      if (oldDayData.containsKey(newDay.id)) {
        // Day exists in both old and new - keep its data
        _plans[newDay.id]!.items.clear();
        _plans[newDay.id]!.items.addAll(oldDayData[newDay.id]!);
        mappedOldDays.add(newDay.id);
      }
    }

    // Step 2: Handle new days (position-based mapping)
    final unmappedOldDays =
        oldDayIds.where((id) => !mappedOldDays.contains(id)).toList();
    int unmappedIndex = 0;

    for (int i = 0; i < _daysOrder.length; i++) {
      final newDay = _daysOrder[i];

      // Skip if this day already has data from overlapping mapping
      if (oldDayData.containsKey(newDay.id)) continue;

      // Map from unmapped old days by position
      if (unmappedIndex < unmappedOldDays.length) {
        final oldDayId = unmappedOldDays[unmappedIndex];
        _plans[newDay.id]!.items.clear();
        _plans[newDay.id]!.items.addAll(oldDayData[oldDayId]!);

        unmappedIndex++;
      } else {
        // No more old data to map, keep empty
      }
    }
  }

  Future<void> _loadSavedRoutine() async {
    final raw = Globals.sharedPreferences.getString("data");

    if (raw == null || raw.isEmpty) return;

    dynamic decoded;
    try {
      decoded = json.decode(raw);
    } catch (_) {
      return;
    }

    if (decoded is! Map<String, dynamic>) {
      return;
    }

    final saved = decoded;

    final metadata = saved["yoga_metadata"];

    if (metadata == null || metadata is! Map<String, dynamic>) {
      return;
    }

    // Use smart mapping for edit mode - maps old days to new days based on day ID
    if (widget.isEdit ?? false) {
      _mapOldDaysToNewDays(metadata);
    } else {
      // Create mode - use ordinal positions (day 1, day 2, day 3...)
      // Match the format used by buildYogaMetadataPayload in controller
      for (int i = 0; i < _daysOrder.length; i++) {
        final d = _daysOrder[i];
        final key = "day ${i + 1}"; // Ordinal position

        final list = metadata[key];

        if (list == null || list is! List) continue;

        _plans[d.id]!.items.clear();

        for (final poseJson in list) {
          if (poseJson is! Map<String, dynamic>) continue;
          final item = _itemFromPoseJson(poseJson);
          if (item != null) _plans[d.id]!.items.add(item);
        }
      }
    }

    _isDirty = false;

    if (mounted) setState(() {});
  }

  Future<List<YogaCategory>> _ensureCategoriesLoaded() async {
    final inFlight = _categoriesFuture;
    if (inFlight != null) {
      try {
        return await inFlight;
      } catch (_) {
        _categoriesFuture = null;
      }
    }
    _categoriesFuture = _fetchCategories();
    return _categoriesFuture!;
  }

  Future<List<YogaCategory>> _fetchCategories() async {
    // Use APIClient with auth interceptor (automatic token caching)
    final apiClient = Get.find<APIClient>();
    const request = RequestObject(
      uri: '/yoga_category_main/all_with_yogas',
      connectTimeout: APIClient.catalogConnectTimeout,
      timeout: APIClient.catalogReceiveTimeout,
    );

    final response = await apiClient.get(request, protected: true);
    final decoded = response;
    if (decoded['status'] == 'success' && decoded['data'] is List) {
      final categories = <YogaCategory>[];
      for (final categoryData in decoded['data']) {
        final category = YogaCategory.fromJson(categoryData);

        // Store yoga poses for this category
        if (categoryData['yogas'] is List) {
          final yogas = (categoryData['yogas'] as List)
              .map((yogaJson) => YogaPose.fromJson(yogaJson))
              .toList();
          _categoryYogasCache[category.id] = yogas;
        }

        categories.add(category);
      }
      return categories;
    }
    throw Exception('Failed to parse categories');
  }

  Future<List<YogaPose>> _fetchYogasByCategory(int categoryId) async {
    // Return cached data from the single API call
    return _categoryYogasCache[categoryId] ?? [];
  }

  void _jumpTo(int newIndex) {
    if (newIndex == _index) return;
    setState(() => _index = newIndex);
    _isProgrammaticJump = true;
    _tabCtrl.animateTo(newIndex);
    _pageCtrl
        .animateToPage(newIndex,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut)
        .whenComplete(() {
      _isProgrammaticJump = false;
      _maybeOfferCopyYogaFromPreviousDay(newIndex);
    });
  }

  void _copyPlanFromDay(int targetDayId, int sourceDayId) {
    final source = _plans[sourceDayId];
    final target = _plans[targetDayId];
    if (source == null || target == null || source.items.isEmpty) return;

    for (final old in target.items) {
      old.setsCtrl.dispose();
      old.secsCtrl.dispose();
    }
    target.items.clear();

    for (final item in source.items) {
      target.items.add(
        DayPoseItem(
          pose: item.pose,
          sets: item.sets,
          seconds: item.seconds,
        ),
      );
    }
    _markDirty();
    setState(() {});
  }

  Future<void> _maybeOfferCopyYogaFromPreviousDay(int dayIndex) async {
    if (dayIndex <= 0 || dayIndex >= _daysOrder.length) return;

    final targetDay = _daysOrder[dayIndex];
    if (_copyPromptShownForDayIds.contains(targetDay.id)) return;

    final targetPlan = _plans[targetDay.id];
    if (targetPlan == null || targetPlan.items.isNotEmpty) return;

    final sources = <({SelectDaysEntity day, int poseCount})>[];
    for (var i = 0; i < dayIndex; i++) {
      final d = _daysOrder[i];
      final count = _plans[d.id]?.items.length ?? 0;
      if (count > 0) {
        sources.add((day: d, poseCount: count));
      }
    }
    if (sources.isEmpty) return;

    _copyPromptShownForDayIds.add(targetDay.id);

    if (!mounted) return;
    final sourceDayId = await CopyDayYogaSuggestionDialog.show(
      context,
      targetDay: targetDay,
      sourceDays: sources,
    );

    if (!mounted || sourceDayId == null) return;
    _copyPlanFromDay(targetDay.id, sourceDayId);
    final count = _plans[targetDay.id]?.items.length ?? 0;
    FlashSnackbar.show(
      context,
      message: 'Copied $count pose${count == 1 ? '' : 's'} to ${targetDay.dayName}',
      messageType: MessageType.success,
    );
  }

  Future<void> _showAddDaysDialog() async {
    final allDays = [
      const SelectDaysEntity(id: 1, dayName: 'Monday', shortName: 'Mon'),
      const SelectDaysEntity(id: 2, dayName: 'Tuesday', shortName: 'Tue'),
      const SelectDaysEntity(id: 3, dayName: 'Wednesday', shortName: 'Wed'),
      const SelectDaysEntity(id: 4, dayName: 'Thursday', shortName: 'Thu'),
      const SelectDaysEntity(id: 5, dayName: 'Friday', shortName: 'Fri'),
      const SelectDaysEntity(id: 6, dayName: 'Saturday', shortName: 'Sat'),
      const SelectDaysEntity(id: 7, dayName: 'Sunday', shortName: 'Sun'),
    ];

    final availableDays = allDays
        .where((d) => !_daysOrder.any((existing) => existing.id == d.id))
        .toList();

    if (availableDays.isEmpty) {
      FlashSnackbar.show(
        context,
        message: 'You have already selected all days of the week',
        messageType: MessageType.warning,
      );
      return;
    }

    final selectedNewDays = <SelectDaysEntity>[];

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Add More Days',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: availableDays.map((day) {
                    final isSelected = selectedNewDays.contains(day);
                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (checked) {
                        setDialogState(() {
                          if (checked == true) {
                            selectedNewDays.add(day);
                          } else {
                            selectedNewDays.remove(day);
                          }
                        });
                      },
                      title: Text(
                        day.dayName,
                        style: GoogleFonts.poppins(),
                      ),
                      activeColor: CustomRoutineTheme.primaryTeal(context),
                      contentPadding: EdgeInsets.zero,
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text('Cancel', style: GoogleFonts.poppins()),
                ),
                FilledButton(
                  onPressed: selectedNewDays.isEmpty
                      ? null
                      : () {
                          Navigator.of(ctx).pop();
                          _addNewDays(selectedNewDays);
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: CustomRoutineTheme.primaryTeal(context),
                  ),
                  child: Text(
                    'Add ${selectedNewDays.length} ${selectedNewDays.length == 1 ? 'Day' : 'Days'}',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addNewDays(List<SelectDaysEntity> newDays) {
    // Add new days to the list
    _daysOrder.addAll(newDays);
    _daysOrder.sort((a, b) => a.id.compareTo(b.id));

    // Create plans for new days
    for (final day in newDays) {
      _plans[day.id] = DayPlan(day: day);
    }

    // Find the index of the first newly added day in the sorted list
    final firstNewDayId = newDays.first.id;
    final newDayIndex = _daysOrder.indexWhere((d) => d.id == firstNewDayId);
    final targetIndex = newDayIndex >= 0 ? newDayIndex : 0;

    // Dispose old controllers
    _tabCtrl.dispose();
    _pageCtrl.dispose();

    // Create new controllers with updated length, set to first new day
    _tabCtrl = TabController(
        length: _daysOrder.length,
        vsync: const _StaticTickerProvider(),
        initialIndex: targetIndex);
    _pageCtrl = PageController(initialPage: targetIndex);

    // Set the index to the first newly added day
    _index = targetIndex;

    // Force rebuild and jump to the new page after build completes
    setState(() {});

    // Jump to the new day's page after the widget rebuilds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageCtrl.hasClients) {
        _pageCtrl.jumpToPage(targetIndex);
        _tabCtrl.animateTo(targetIndex);
      }
      _maybeOfferCopyYogaFromPreviousDay(targetIndex);
    });

    FlashSnackbar.show(
      context,
      message:
          '${newDays.length} ${newDays.length == 1 ? 'day' : 'days'} added successfully',
      messageType: MessageType.success,
    );
  }

  Future<void> _removeDay(SelectDaysEntity day) async {
    // Prevent removing if only one day left
    if (_daysOrder.length <= 1) {
      FlashSnackbar.show(
        context,
        message: 'At least one day is required for a routine',
        messageType: MessageType.warning,
      );
      return;
    }

    // Show confirmation if day has yoga poses
    final hasYogas = _plans[day.id]?.items.isNotEmpty ?? false;
    if (hasYogas) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Remove ${day.dayName}?',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          content: Text(
            'This day has ${_plans[day.id]!.items.length} yoga pose(s). Are you sure you want to remove it?',
            style: GoogleFonts.poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: GoogleFonts.poppins()),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.red),
              child: Text('Remove',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    // Remove the day
    _daysOrder.remove(day);
    _plans.remove(day.id);
    _markDirty();

    // Dispose old controllers
    final oldIndex = _index;
    _tabCtrl.dispose();
    _pageCtrl.dispose();

    // Create new controllers with updated length
    _tabCtrl = TabController(
        length: _daysOrder.length, vsync: const _StaticTickerProvider());
    final safeIndex =
        oldIndex >= _daysOrder.length ? _daysOrder.length - 1 : oldIndex;
    _pageCtrl = PageController(initialPage: safeIndex);
    _index = safeIndex;

    // Force rebuild
    setState(() {});

    FlashSnackbar.show(
      context,
      message: '${day.dayName} has been removed',
      messageType: MessageType.success,
    );
  }

  void _onTabTapped(int tappedIndex) {
    if (_isProgrammaticJump) return;
    _jumpTo(tappedIndex);
    _updateScrollIndicators();
  }

  void _onPageChanged(int page) {
    if (_isProgrammaticJump) return;
    _jumpTo(page);
    _updateScrollIndicators();
  }

  void _nextTutorialStep() {
    if (_tutorialStep < 5) {
      setState(() => _tutorialStep++);
    } else {
      _closeTutorial();
    }
  }

  void _closeTutorial() {
    setState(() => _showTutorial = false);
    Globals.sharedPreferences.setBool('seen_yoga_selection_tutorial', true);
  }

  Widget _buildTutorialOverlay() {
    if (!_showTutorial) return const SizedBox.shrink();

    final tutorials = [
      {
        'key': _addDaysButtonKey,
        'title': 'Add More Days',
        'description': 'Click here to add additional days to your routine',
        'shape': 'circle'
      },
      {
        'key': _tabsKey,
        'title': 'Day Tabs',
        'description':
            'Switch between days. Click × to remove a day. Badge shows yoga count',
        'shape': 'rectangle'
      },
      {
        'key': _removeDayButtonKey,
        'title': 'Remove Day',
        'description':
            'Click the × icon on a day tab to remove that day from your routine',
        'shape': 'circle'
      },
      {
        'key': _addYogaButtonKey,
        'title': 'Add Yoga Poses',
        'description': 'Click to select yoga poses for this day',
        'shape': 'rectangle'
      },
      {
        'key': _previewButtonKey,
        'title': 'Preview',
        'description': 'Preview all your yoga selections before saving',
        'shape': 'rectangle'
      },
      {
        'key': _saveButtonKey,
        'title': 'Save Routine',
        'description': 'Save your custom yoga routine',
        'shape': 'rectangle'
      },
    ];

    if (_tutorialStep >= tutorials.length) return const SizedBox.shrink();

    final currentTutorial = tutorials[_tutorialStep];
    final targetKey = currentTutorial['key'] as GlobalKey;
    final shape = currentTutorial['shape'] as String;

    // Get widget position and size
    final RenderBox? renderBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;

    // If widget doesn't exist yet, skip to next step
    if (renderBox == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _showTutorial) {
          _nextTutorialStep();
        }
      });
      return const SizedBox.shrink();
    }

    final size = renderBox.size;
    final position = renderBox.localToGlobal(Offset.zero);

    // Check if widget is visible on screen (for Add Yoga button which can be scrolled off)
    final screenHeight = MediaQuery.of(context).size.height;
    final isVisible =
        position.dy >= 0 && position.dy + size.height <= screenHeight;

    if (!isVisible) {
      // Widget is off-screen, skip to next step
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _showTutorial) {
          _nextTutorialStep();
        }
      });
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        // Semi-transparent overlay
        GestureDetector(
          onTap: _closeTutorial,
          child: Container(
            color: AppColors.black.withValues(alpha: 0.7),
          ),
        ),
        // Highlighted area (circle or rectangle)
        Positioned(
          left: position.dx - 10,
          top: position.dy - 10,
          child: IgnorePointer(
            child: Container(
              width: size.width + 20,
              height: size.height + 20,
              decoration: BoxDecoration(
                shape: shape == 'circle' ? BoxShape.circle : BoxShape.rectangle,
                borderRadius:
                    shape == 'rectangle' ? BorderRadius.circular(16) : null,
                border: Border.all(color: AppColors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.white.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
            ),
          ),
        ),
        // Tutorial card
        Positioned(
          left: 20,
          right: 20,
          bottom: 100,
          child: Material(
            color: CustomRoutineTheme.cardSurface(context),
            borderRadius: BorderRadius.circular(16),
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Instructions',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CustomRoutineTheme.primaryTeal(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: CustomRoutineTheme.primaryTeal(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_tutorialStep + 1}/${tutorials.length}',
                          style: GoogleFonts.poppins(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _closeTutorial,
                        icon: Icon(
                          Icons.close,
                          color: CustomRoutineTheme.bodyText(context),
                        ),
                        iconSize: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentTutorial['title'] as String,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CustomRoutineTheme.headingText(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currentTutorial['description'] as String,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: CustomRoutineTheme.bodyText(context),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_tutorialStep > 0)
                        TextButton(
                          onPressed: () => setState(() => _tutorialStep--),
                          child: Text('Back', style: GoogleFonts.poppins()),
                        )
                      else
                        const SizedBox(),
                      FilledButton(
                        onPressed: _nextTutorialStep,
                        style: FilledButton.styleFrom(
                            backgroundColor: CustomRoutineTheme.primaryTeal(context)),
                        child: Text(
                          _tutorialStep < tutorials.length - 1
                              ? 'Next'
                              : 'Got it!',
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openAddYogaSheet(DayPlan plan) async {
    List<YogaCategory> categories;
    try {
      categories = await _ensureCategoriesLoaded();
    } catch (_) {
      if (!mounted) return;
      FlashSnackbar.show(
        context,
        message:
            'Could not load yoga poses. Check your connection and try again.',
      );
      return;
    }
    if (!mounted) return;

    Map<String, int> initialCountsFromPlan() {
      final map = <String, int>{};
      for (final it in plan.items) {
        final key = '${it.pose.id}';
        map[key] = (map[key] ?? 0) + 1;
      }
      return map;
    }

    showAppModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      builder: (sheetContext) {
        final height = tallBottomSheetHeight(sheetContext);
        return SizedBox(
          height: height,
          child: CategoryPosePicker(
            categories: categories,
            loadYogas: _fetchYogasByCategory,
            initialCounts: initialCountsFromPlan(),
            onApplyItems: (additions) {
              setState(() {
                for (final add in additions) {
                  plan.items.add(DayPoseItem(
                    pose: add.pose,
                    sets: add.sets,
                    seconds: add.seconds,
                  ));
                }
              });
              _markDirty();
              Navigator.pop(sheetContext);
            },
            title: 'Select for ${plan.day.dayName}',
          ),
        );
      },
    );
  }

  List<int> _buildSelectedDayIdsPayload() {
    // Return actual ISO weekday IDs (1=Mon, 2=Tue, ..., 7=Sun)
    // The backend days_list field should always store the real weekday IDs
    // so the home screen can correctly map: days_list[i] → metadata["day ${i+1}"]
    return _daysOrder.map((d) => d.id).toList();
  }

  List<int> _getActualDayIds() {
    // Same as _buildSelectedDayIdsPayload - kept for clarity
    // Return the actual ISO weekday IDs (1=Mon, 2=Tue, ..., 7=Sun)
    // Used for saving to SharedPreferences and syncing to server
    return _daysOrder.map((d) => d.id).toList();
  }

  Map<String, List<Map<String, dynamic>>> _buildYogaMetadataPayload() {
    final Map<String, List<Map<String, dynamic>>> meta = {};

    // Use ordinal position (1, 2, 3...) instead of actual day ID for metadata keys
    // This ensures sequential day keys that the home screen expects
    for (int i = 0; i < _daysOrder.length; i++) {
      final d = _daysOrder[i];
      final items = _plans[d.id]!.items;

      // Use ordinal position: day 1, day 2, day 3, etc.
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

  Future<void> _pushActiveRoutineToHome({
    required int routineId,
    required String routineName,
    required Map<String, dynamic> basePayload,
    required Map<String, dynamic> savedJson,
    required List<int> dayPrefs,
    required Map<String, List<Map<String, dynamic>>> yogaMeta,
  }) async {
    final sortedDays = HomeScreenUtils.normalizeIsoWeekdayList(dayPrefs);

    final rawStart = savedJson['start_date'] ??
        savedJson['startDate'] ??
        savedJson['start_Date'] ??
        basePayload['start_Date'] ??
        basePayload['start_date'];
    final rawEnd = savedJson['end_date'] ??
        savedJson['endDate'] ??
        savedJson['end_date '] ??
        basePayload['end_date'] ??
        basePayload['endDate'];

    String? normStart;
    String? normEnd;
    int? progDays;
    if (rawStart is String && rawStart.isNotEmpty) {
      normStart = rawStart;
    } else if (rawStart is DateTime) {
      normStart = _df.format(rawStart);
    }
    if (rawEnd is String && rawEnd.isNotEmpty) {
      normEnd = rawEnd;
    } else if (rawEnd is DateTime) {
      normEnd = _df.format(rawEnd);
    }
    if (normStart != null && normEnd != null) {
      final s = DateTime.tryParse(normStart);
      final e = DateTime.tryParse(normEnd);
      if (s != null && e != null) {
        progDays = e.difference(s).inDays + 1;
        if (progDays < 1) progDays = 1;
      }
    }
    if (progDays == null) {
      progDays = widget.endDate.difference(widget.startDate).inDays + 1;
      if (progDays < 1) progDays = 1;
    }

    final merged = <String, dynamic>{
      ...basePayload,
      if (savedJson.isNotEmpty) ...savedJson,
      'routine_yoga_id': routineId,
      'id': routineId,
      'routine_yoga_name': routineName,
      'day_preference': 'selected',
      'days_list': sortedDays,
      'daysList': sortedDays,
      'yoga_metadata': yogaMeta,
      if (normStart != null) 'start_date': normStart,
      if (normStart != null) 'startDate': normStart,
      if (normStart != null) 'start_Date': normStart,
      if (normEnd != null) 'end_date': normEnd,
      if (normEnd != null) 'endDate': normEnd,
      if (progDays != null) 'program_days': progDays,
    };

    await _markRoutineSelectedLocally(
      id: routineId,
      name: routineName,
      routineJson: merged,
    );

    final userId = Globals.sharedPreferences.getString('user_id');
    if (Get.isRegistered<RoutineService>()) {
      await Get.find<RoutineService>().mergeSingleRoutineIntoCache(
        merged,
        userId: userId,
      );
    }

    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().applySelectedRoutineSnapshot(
        routineId: routineId,
        routineJson: merged,
        dayPrefs: sortedDays,
      );
    }
  }

  Future<bool> _replaceDayListOnServer(List<int> days) async {
    try {
      final userId = Globals.sharedPreferences.getString('user_id') ?? '';
      if (userId.isEmpty) return false;

      // Use APIClient with auth interceptor (automatic token caching)
      final apiClient = Get.find<APIClient>();
      final request = RequestObject(
        uri: '/users/$userId/day-list',
        payload: {'days': days},
        timeout: const Duration(seconds: 10),
      );

      await apiClient.put(request, protected: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _setSelectedRoutineOnServer({
    required String userId,
    required int routineId,
    int? programDays,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      // Use APIClient with auth interceptor (automatic token caching)
      final apiClient = Get.find<APIClient>();
      final payload = <String, dynamic>{
        'user_id': userId,
        'routine_id': routineId,
      };
      if (programDays != null) payload['program_days'] = programDays;
      if (startDate != null) {
        payload['start_date'] =
            '${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
      }
      if (endDate != null) {
        payload['end_date'] =
            '${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
      }
      final request = RequestObject(
        uri: '/users/update-selected-routine',
        payload: payload,
        timeout: const Duration(seconds: 10),
      );
      await apiClient.post(request, protected: true);
    } catch (_) {}
  }

  Future<void> _markRoutineSelectedLocally({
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

  Future<void> _saveRoutine() async {
    // Validate that all selected days have at least one yoga pose
    final emptyDays = <String>[];
    for (final d in _daysOrder) {
      if (_plans[d.id]!.items.isEmpty) {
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

    final allItems = _plans.values.expand((p) => p.items).toList();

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

    final bool isTrainerMode =
        (Globals.sharedPreferences.getBool('isTrainerLoggedIn') ?? false) ||
            ((Globals.sharedPreferences.getString('trainer_access_token') ?? '')
                .isNotEmpty);

    if (!isTrainerMode) {
      final createdByEmail = Globals.sharedPreferences.getString('email') ??
          Globals.sharedPreferences.getString('user_email') ??
          Globals.sharedPreferences.getString('userEmail');
      if (createdByEmail == null || createdByEmail.isEmpty) {
        FlashSnackbar.show(
          context,
          message: 'User email not found. Please log in again.',
          messageType: MessageType.error,
        );
        return;
      }
    }
    final currentUserId = Globals.sharedPreferences.getString('user_id') ?? '';

    final selectedIds =
        _buildSelectedDayIdsPayload(); // Ordinal positions for days_list
    final actualDayIds = _getActualDayIds(); // Real weekday IDs for preferences
    final yogaMeta = _buildYogaMetadataPayload();

    if (selectedIds.isEmpty) {
      FlashSnackbar.show(
        context,
        message: 'Please select at least one day',
        messageType: MessageType.warning,
      );
      return;
    }

    // Don't save day preferences yet - only if user chooses to set as active routine
    // await _saveDaysToPrefs(selectedIds);
    // final daySyncOk = await _replaceDayListOnServer(selectedIds);

    final basePayload = {
      "routine_yoga_name": widget.routineName,
      "description": widget.description,
      "routine_type": widget.routineType,
      "difficulty_level": widget.routineDifficulty,
      "activity_type": "custom",
      "day_preference": "selected",
      "days_list": selectedIds,
      "yoga_metadata": yogaMeta,
      "start_Date": _df.format(widget.startDate),
      "end_date": _df.format(widget.endDate),
      "status": "active",
      "created_by": Globals.sharedPreferences.getString('email') ??
          Globals.sharedPreferences.getString('user_email') ??
          Globals.sharedPreferences.getString('userEmail'),
    };

    final bool isUpdate = (widget.isEdit ?? false) && (widget.routineId > 0);

    // Trainer portal: create routine for trainer account, optionally assign to selected member.
    if (isTrainerMode) {
      Get.dialog(
        Center(
            child: CircularProgressIndicator(
                color: CustomRoutineTheme.primaryTeal(context))),
        barrierDismissible: false,
      );
      try {
        final svc = TrainerPortalService();
        final payload = {
          'routine_name': widget.routineName,
          'description': widget.description,
          'routine_type': widget.routineType,
          'difficulty_level': widget.routineDifficulty ?? 'beginner',
          'day_preference': 'selected',
          'days_list': selectedIds,
          'yoga_metadata': yogaMeta,
          'start_Date': _df.format(widget.startDate),
          'end_date': _df.format(widget.endDate),
        };
        if (widget.trainerMemberUserId != null &&
            widget.trainerMemberUserId!.trim().isNotEmpty) {
          await svc.createAndAssignRoutine(
            userId: widget.trainerMemberUserId!,
            payload: payload,
          );
        } else if (isUpdate) {
          await svc.updateTrainerRoutine(
            routineId: widget.routineId,
            payload: payload,
          );
        } else {
          await svc.createTrainerRoutine(payload: payload);
        }
        if (mounted) {
          Navigator.of(context, rootNavigator: true).maybePop();
        }
        await Globals.sharedPreferences.remove("data");
        await Globals.sharedPreferences.remove("isEdit");
        setState(() => _isDirty = false);
        FlashSnackbar.show(
          context,
          message: widget.trainerMemberUserId != null
              ? 'Routine created and assigned to your member.'
              : (isUpdate ? 'Routine updated successfully.' : 'Routine created successfully.'),
          messageType: MessageType.success,
          duration: 2,
        );
        if (mounted) {
          context.go(Routes.trainerHome);
        }
      } catch (e) {
        if (mounted) {
          Navigator.of(context, rootNavigator: true).maybePop();
        }
        FlashSnackbar.show(
          context,
          message: 'Could not save routine: $e',
          messageType: MessageType.error,
        );
      }
      return;
    }

    // For active routine edits, check if days changed BEFORE showing loading
    if (isUpdate) {
      final currentSelectedId =
          Globals.sharedPreferences.getInt('selected_routine') ??
              Globals.sharedPreferences.getInt('selected_routine_id');

      // If editing the currently selected routine, check if days changed
      if (currentSelectedId == widget.routineId) {
        // Get old day preferences
        final oldDaysList =
            Globals.sharedPreferences.getStringList('day_list') ?? [];
        final oldDays = oldDaysList
            .map((e) => int.tryParse(e) ?? 0)
            .where((e) => e > 0)
            .toList();
        final newDays =
            actualDayIds; // Use actual day IDs, not ordinal positions

        // Check if days changed
        final daysChanged = !_areDaysEqual(oldDays, newDays);

        if (daysChanged) {
          // Show confirmation dialog for day preference change BEFORE loading
          final shouldUpdateDays = await _showDayPreferenceChangeDialog(
            oldDays: oldDays,
            newDays: newDays,
          );

          if (shouldUpdateDays != true) {
            // User cancelled, don't save anything and stay on page
            return;
          }
        }
      }
    }

    // Show loading dialog after user confirms (or if no confirmation needed)
    Get.dialog(
      Center(
          child: CircularProgressIndicator(
              color: CustomRoutineTheme.primaryTeal(context))),
      barrierDismissible: false,
    );

    // Use APIClient with auth interceptor (automatic token caching)
    final apiClient = Get.find<APIClient>();
    final endpoint =
        isUpdate ? "/yoga-routines/${widget.routineId}" : "/yoga-routines";

    try {
      Map<String, dynamic> savedJson = {};

      if (isUpdate) {
        final updatePayload = {
          "routine_yoga_name": basePayload["routine_yoga_name"],
          "description": basePayload["description"],
          "routine_type": basePayload["routine_type"],
          "difficulty_level": basePayload["difficulty_level"],
          "activity_type": basePayload["activity_type"],
          "day_preference": basePayload["day_preference"],
          "days_list": basePayload["days_list"],
          "yoga_metadata": basePayload["yoga_metadata"],
          "start_Date": basePayload["start_Date"],
          "end_date": basePayload["end_date"],
          "status": basePayload["status"],
          "created_by": basePayload["created_by"],
        };

        final request = RequestObject(
          uri: endpoint,
          payload: updatePayload,
          timeout: const Duration(seconds: 10),
        );
        savedJson = await apiClient.put(request, protected: true);
      } else {
        final request = RequestObject(
          uri: endpoint,
          payload: basePayload,
          timeout: const Duration(seconds: 10),
        );
        savedJson = await apiClient.post(request, protected: true);
      }

      if (mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
      }

      // APIClient returns the response data directly

      final int savedId = () {
        final v = savedJson['routine_yoga_id'] ??
            savedJson['id'] ??
            savedJson['routine_id'] ??
            (isUpdate ? widget.routineId : null);
        final int? asInt = v is int ? v : int.tryParse('${v ?? ''}');
        return asInt ?? 0;
      }();

      final String savedName = () {
        final names = [
          savedJson['routine_yoga_name'],
          savedJson['name'],
          savedJson['routine_name'],
          widget.routineName,
        ];
        for (final n in names) {
          if (n is String && n.trim().isNotEmpty) return n;
        }
        return 'Routine';
      }();

      // Don't show daySyncOk warning since we're not syncing yet
      // if (!daySyncOk) {
      //   Get.snackbar('Note', 'Could not sync day preference to server now.',
      //       backgroundColor: AppColors.orange, colorText: AppColors.white);
      // }

      // Don't set as selected on server yet - let the user decide in the dialog
      // if (currentUserId.isNotEmpty && savedId > 0) {
      //   await _setSelectedRoutineOnServer(
      //     userId: currentUserId,
      //     routineId: savedId,
      //   );
      // }

      // Don't mark as selected yet - let the user decide in the dialog
      // await _markRoutineSelectedLocally(
      //   id: savedId,
      //   name: savedName,
      //   routineJson: savedJson.isNotEmpty ? savedJson : basePayload,
      // );

      // Don't remove selectedRoutineLevel yet - only if user chooses to set as active
      // await Globals.sharedPreferences.remove('selectedRoutineLevel');

      setState(() => _isDirty = false);

      FlashSnackbar.show(
        context,
        message: isUpdate
            ? 'Routine updated successfully!'
            : 'Routine created successfully!',
        messageType: MessageType.success,
        duration: 2,
      );

      // Clean up shared preferences
      await Globals.sharedPreferences.remove("data");
      await Globals.sharedPreferences.remove("isEdit");

      if (!mounted) return;

      if (isUpdate) {
        // For updates, check if this is the currently selected routine
        final currentSelectedId =
            Globals.sharedPreferences.getInt('selected_routine') ??
                Globals.sharedPreferences.getInt('selected_routine_id');

        // If editing the currently selected routine, update day preferences
        if (currentSelectedId == savedId) {
          // Show loading dialog while updating
          Get.dialog(
            Center(
            child: CircularProgressIndicator(
                color: CustomRoutineTheme.primaryTeal(context))),
            barrierDismissible: false,
          );

          final daySyncOk = await _replaceDayListOnServer(actualDayIds);
          if (!daySyncOk) {
            FlashSnackbar.show(
              context,
              message: 'Could not sync day preference to server now.',
              messageType: MessageType.warning,
            );
          }
          final editProgramDays = widget.endDate.difference(widget.startDate).inDays + 1;
          if (currentUserId.isNotEmpty && savedId > 0) {
            await _setSelectedRoutineOnServer(
              userId: currentUserId,
              routineId: savedId,
              programDays: editProgramDays > 0 ? editProgramDays : null,
              startDate: widget.startDate,
              endDate: widget.endDate,
            );
          }
          await _pushActiveRoutineToHome(
            routineId: savedId,
            routineName: savedName,
            basePayload: basePayload,
            savedJson: savedJson,
            dayPrefs: actualDayIds,
            yogaMeta: yogaMeta,
          );

          // Set flag to force home screen to reload (bypasses 5-second cache)
          await Globals.sharedPreferences.setBool('force_routine_reload', true);

          // Close loading dialog
          if (mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }

          // For active routine edits, go back to Home (Yoga tab) to see updated counts
          Get.until((route) => route.isFirst);
          final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
          context.go('/yoga-home?tab=0&reload=$timestamp');
          return; // Early return for active routine edits
        }

        Get.until((route) => route.isFirst);
        final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        context.go('/yoga-home?tab=3&reload=$timestamp');
      } else {
        // For new routines, show dialog to ask about selection
        final shouldSelectNew = await _showSelectRoutineDialog();

        if (shouldSelectNew == true) {
          // Show loading dialog while setting as active
          Get.dialog(
            Center(
            child: CircularProgressIndicator(
                color: CustomRoutineTheme.primaryTeal(context))),
            barrierDismissible: false,
          );

          // Set as active routine - update day preferences, set on server and locally
          final daySyncOk = await _replaceDayListOnServer(actualDayIds);
          if (!daySyncOk) {
            FlashSnackbar.show(
              context,
              message: 'Could not sync day preference to server now.',
              messageType: MessageType.warning,
            );
          }
          if (currentUserId.isNotEmpty && savedId > 0) {
            final progDays = widget.endDate.difference(widget.startDate).inDays + 1;
            await _setSelectedRoutineOnServer(
              userId: currentUserId,
              routineId: savedId,
              programDays: progDays > 0 ? progDays : null,
              startDate: widget.startDate,
              endDate: widget.endDate,
            );
          }
          await _pushActiveRoutineToHome(
            routineId: savedId,
            routineName: savedName,
            basePayload: basePayload,
            savedJson: savedJson,
            dayPrefs: actualDayIds,
            yogaMeta: yogaMeta,
          );
          // Clear old routine level when setting new active routine
          await Globals.sharedPreferences.remove('selectedRoutineLevel');

          // Set flag to force home screen to reload (bypasses 5-second cache)
          await Globals.sharedPreferences.setBool('force_routine_reload', true);

          // Close loading dialog
          if (mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }

          Get.until((route) => route.isFirst);
          // Then update the tab parameter
          final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
          context.go('/yoga-home?tab=0&reload=$timestamp');
        } else if (shouldSelectNew == false) {
          // Save for Later - routine saved but not activated, just navigate to My Routines
          FlashSnackbar.show(
            context,
            message:
                'Routine saved! You can activate it anytime from My Routines.',
            messageType: MessageType.success,
            duration: 3,
          );
          // Pop all GetX pages until we're back at the GoRouter-managed HomeScreen
          Get.until((route) => route.isFirst);
          // Then update the tab parameter
          final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
          context.go('/yoga-home?tab=3&reload=$timestamp');
        } else {
          // Cancelled - go back to My Routines
          // Pop all GetX pages until we're back at the GoRouter-managed HomeScreen
          Get.until((route) => route.isFirst);
          // Then update the tab parameter
          final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
          context.go('/yoga-home?tab=3&reload=$timestamp');
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
      }
      FlashSnackbar.show(
        context,
        message: 'Something went wrong while saving',
        messageType: MessageType.error,
      );
    }
  }

  Future<bool?> _showSelectRoutineDialog() async {
    final selectedRoutineId =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selected_routine_id');
    final selectedRoutineName =
        Globals.sharedPreferences.getString('selectedRoutineName') ??
            'Current Routine';

    final hasSelectedRoutine = selectedRoutineId != null;

    // Get old day preferences if updating active routine
    final oldDaysList =
        Globals.sharedPreferences.getStringList('day_list') ?? [];
    final oldDays = oldDaysList
        .map((e) => int.tryParse(e) ?? 0)
        .where((e) => e > 0)
        .toList();
    final newDays = _daysOrder.map((d) => d.id).toList();

    // Check if days changed
    final daysChanged = !_areDaysEqual(oldDays, newDays);

    // Show dialog to choose
    return await showAppModalBottomSheet<bool>(
      context: context,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (ctx) {
        return PopScope(
            canPop: false,
            onPopInvoked: (didPop) async {
              // Prevent back button from dismissing the dialog
              if (!didPop) {
                // User must choose an option
                return;
              }
            },
            child: BottomSheetSafeBody(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Material(
                  color: CustomRoutineTheme.cardSurface(ctx),
                  elevation: 2,
                  borderRadius: BorderRadius.circular(16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                    ),
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.teal700,
                                    AppColors.teal500
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.check_circle_outline,
                                size: 36,
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Routine Created!',
                              style: GoogleFonts.lato(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: CustomRoutineTheme.headingText(ctx),
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (!hasSelectedRoutine) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.orange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: AppColors.orange
                                          .withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline,
                                        color: AppColors.orange, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'You don\'t have any active routine',
                                        style: GoogleFonts.lato(
                                          fontSize: 13,
                                          color: AppColors.orange
                                              .withValues(alpha: 0.9),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Would you like to set this as your active routine?',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: CustomRoutineTheme.mutedText(ctx),
                                  height: 1.4,
                                ),
                              ),
                            ] else ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.teal700.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: AppColors.teal700
                                          .withValues(alpha: 0.3)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.fitness_center,
                                            color: AppColors.teal700, size: 18),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Current Active Routine',
                                          style: GoogleFonts.lato(
                                            fontSize: 13,
                                            color: AppColors.teal700,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      selectedRoutineName,
                                      style: GoogleFonts.lato(
                                        fontSize: 14,
                                        color: CustomRoutineTheme.bodyText(ctx),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (daysChanged && oldDays.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Divider(
                                          height: 1,
                                          color: AppColors.teal700
                                              .withValues(alpha: 0.2)),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Day Preference Changes:',
                                        style: GoogleFonts.lato(
                                          fontSize: 12,
                                          color: AppColors.teal700,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildDayChips(
                                                oldDays, 'Old', AppColors.grey),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 8),
                                            child: Icon(Icons.arrow_forward,
                                                size: 16,
                                                color: AppColors.teal700),
                                          ),
                                          Expanded(
                                            child: _buildDayChips(newDays,
                                                'New', AppColors.teal700),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Would you like to replace it with this new routine?',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: CustomRoutineTheme.mutedText(ctx),
                                  height: 1.4,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryButtonColor,
                                minimumSize: const Size(double.infinity, 48),
                              ),
                              icon: const Icon(Icons.play_arrow),
                              label: Text(hasSelectedRoutine
                                  ? 'Replace & Set as Active'
                                  : 'Set as Active Routine'),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 48),
                              ),
                              icon: const Icon(Icons.bookmark_outline),
                              label: Text(hasSelectedRoutine
                                  ? 'Keep Current & View All'
                                  : 'Save for Later'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ));
      },
    );
  }

  Future<bool?> _showDayPreferenceChangeDialog({
    required List<int> oldDays,
    required List<int> newDays,
  }) async {
    return await showAppModalBottomSheet<bool>(
      context: context,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (ctx) {
        return PopScope(
          canPop: false,
          onPopInvoked: (didPop) async {
            if (!didPop) {
              return;
            }
          },
          child: BottomSheetSafeBody(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Material(
                color: CustomRoutineTheme.cardSurface(ctx),
                elevation: 2,
                borderRadius: BorderRadius.circular(16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.orange,
                                  AppColors.orange.withValues(alpha: 0.7)
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.warning_amber_rounded,
                              size: 36,
                              color: AppColors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Day Preference Changed',
                            style: GoogleFonts.lato(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: CustomRoutineTheme.headingText(ctx),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color:
                                      AppColors.orange.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today,
                                        color: AppColors.orange, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Active Routine Day Changes',
                                      style: GoogleFonts.lato(
                                        fontSize: 13,
                                        color: AppColors.orange,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildDayChips(
                                          oldDays, 'Current', AppColors.grey),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 8),
                                      child: Icon(Icons.arrow_forward,
                                          size: 16, color: AppColors.orange),
                                    ),
                                    Expanded(
                                      child: _buildDayChips(
                                          newDays, 'New', AppColors.orange),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'You are editing your active routine. Changing the day preference will update when this routine is scheduled.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              color: CustomRoutineTheme.mutedText(ctx),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Do you want to update the day preference?',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              color: CustomRoutineTheme.bodyText(ctx),
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryButtonColor,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                            icon: const Icon(Icons.check_circle),
                            label: const Text('Update Day Preference'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                            ),
                            icon: const Icon(Icons.cancel),
                            label: const Text('Cancel'),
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
      },
    );
  }

  bool _areDaysEqual(List<int> days1, List<int> days2) {
    if (days1.length != days2.length) return false;
    final sorted1 = List<int>.from(days1)..sort();
    final sorted2 = List<int>.from(days2)..sort();
    for (int i = 0; i < sorted1.length; i++) {
      if (sorted1[i] != sorted2[i]) return false;
    }
    return true;
  }

  Widget _buildDayChips(List<int> dayIds, String label, Color color) {
    final dayNames = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 11,
            color: color.withValues(alpha: 0.7),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: dayIds.map((id) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Text(
                id > 0 && id < 8 ? dayNames[id] : '?',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<bool> _confirmDiscardDialog() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Text('Discard changes?',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            content: Text(
              'You have unsaved additions/changes. Do you want to close without saving?',
              style: GoogleFonts.poppins(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('Cancel', style: GoogleFonts.poppins()),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text('Discard',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    _context = context;
    _ensureInitialized();
    final totalSelected =
        _plans.values.fold<int>(0, (sum, p) => sum + p.items.length);

    return Obx(() {
      _refreshTick.value;
      return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        if (!_isDirty) {
          if (mounted) Navigator.of(context).pop();
          return;
        }
        final ok = await _confirmDiscardDialog();
        if (ok && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(
                (widget.isEdit ?? false)
                    ? "Edit Yoga Routine"
                    : "Add Yoga For Routine",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  color: HomeScreenTheme.appBarChromeForeground(context),
                ),
              ),
              backgroundColor: HomeScreenTheme.appBarSolidFill(context),
              foregroundColor: HomeScreenTheme.appBarChromeForeground(context),
              elevation: 0,
              systemOverlayStyle: HomeScreenTheme.systemUiOverlay(context),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  Get.off(() => CreateRoutinePage(
                      trainerAssignMemberUserId: widget.trainerMemberUserId));
                },
              ),
              actions: [
                if (_daysOrder.length < 7)
                  IconButton(
                    key: _addDaysButtonKey,
                    onPressed: _showAddDaysDialog,
                    icon: const Icon(Icons.add_circle_outline),
                    tooltip: 'Add More Days',
                  ),
                IconButton(
                  onPressed: () {
                    Globals.sharedPreferences
                        .setBool('seen_yoga_selection_tutorial', false);
                    setState(() {
                      _showTutorial = true;
                      _tutorialStep = 0;
                    });
                  },
                  icon: const Icon(Icons.help_outline),
                  tooltip: 'Show Tutorial',
                ),
              ],
            ),
            body: Column(
              children: [
                if (_daysOrder.isNotEmpty)
                  Stack(
                    children: [
                      NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is ScrollUpdateNotification) {
                            // Update indicators when TabBar scrolls
                            if (mounted) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) {
                                  setState(() {
                                    _canScrollLeft = _index > 0;
                                    _canScrollRight =
                                        _index < _daysOrder.length - 1;
                                  });
                                }
                              });
                            }
                          }
                          return false;
                        },
                        child: Container(
                          key: _tabsKey,
                          height: 56,
                          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: CustomRoutineTheme.cardSurface(context),
                            border: Border.all(
                              color: CustomRoutineTheme.border(context),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: CustomRoutineTheme.cardShadow(context),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TabBar(
                            controller: _tabCtrl,
                            isScrollable: true,
                            tabAlignment: TabAlignment.start,
                            padding: EdgeInsets.zero,
                            onTap: _onTabTapped,
                            indicatorSize: TabBarIndicatorSize.tab,
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            indicatorPadding: EdgeInsets.zero,
                            indicator: BoxDecoration(
                              color: CustomRoutineTheme.primaryTeal(context),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: CustomRoutineTheme.primaryTeal(context)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            labelColor: AppColors.white,
                            unselectedLabelColor:
                                CustomRoutineTheme.bodyText(context),
                            dividerColor: AppColors.transparent,
                            tabs: List.generate(_daysOrder.length, (i) {
                              final d = _daysOrder[i];
                              final cnt = _plans[d.id]!.items.length;
                              final isSelected = _index == i;
                              return Tab(
                                key: ValueKey('day-tab-${d.id}'),
                                height: 44,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        d.dayName,
                                        style: GoogleFonts.poppins(
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          fontSize: 13.5,
                                          letterSpacing: 0.2,
                                          color: isSelected
                                              ? AppColors.white
                                              : CustomRoutineTheme.bodyText(
                                                  context),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.white
                                              : CustomRoutineTheme
                                                  .accentSurface(context),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: isSelected
                                              ? null
                                              : Border.all(
                                                  color: CustomRoutineTheme
                                                      .border(context),
                                                  width: 1,
                                                ),
                                        ),
                                        child: Text(
                                          '$cnt',
                                          style: GoogleFonts.poppins(
                                            color: isSelected
                                                ? CustomRoutineTheme.primaryTeal(
                                                    context)
                                                : CustomRoutineTheme.mutedText(
                                                    context),
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                      if (_daysOrder.length > 1)
                                        const SizedBox(width: 6),
                                      if (_daysOrder.length > 1)
                                        Tooltip(
                                          message: 'Remove ${d.dayName}',
                                          child: InkWell(
                                            key: i == 0
                                                ? _removeDayButtonKey
                                                : null,
                                            onTap: () => _removeDay(d),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? AppColors.white
                                                        .withValues(alpha: 0.2)
                                                    : AppColors.transparent,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                                color: isSelected
                                                    ? AppColors.white
                                                    : CustomRoutineTheme
                                                        .mutedText(context),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      // Left swipe indicator
                      if (_canScrollLeft)
                        Positioned(
                          left: 0,
                          top: 20,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: _canScrollLeft ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 300),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: CustomRoutineTheme.primaryTeal(context),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.black
                                          .withValues(alpha: 0.2),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.chevron_left,
                                    color: AppColors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Right swipe indicator
                      if (_canScrollRight)
                        Positioned(
                          right: 0,
                          top: 20,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: _canScrollRight ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 300),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: CustomRoutineTheme.primaryTeal(context),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.black
                                          .withValues(alpha: 0.2),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.chevron_right,
                                    color: AppColors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageCtrl,
                    onPageChanged: _onPageChanged,
                    itemCount: _daysOrder.length,
                    itemBuilder: (context, index) {
                      final d = _daysOrder[index];
                      final plan = _plans[d.id]!;
                      return SingleChildScrollView(
                        key: ValueKey('day-page-${d.id}'),
                        primary: false,
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
                        child: DaySection(
                          plan: plan,
                          open: true,
                          onToggle: () {},
                          onAddYoga: () => _openAddYogaSheet(plan),
                          onRemoveItem: (i) => setState(() {
                            plan.items.removeAt(i);
                            _markDirty();
                          }),
                          addYogaButtonKey:
                              _index == index ? _addYogaButtonKey : null,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            bottomNavigationBar: BottomBar(
              totalSelected: totalSelected,
              onPreview: _preview,
              onCreate: _saveRoutine,
              isEdit: widget.isEdit ?? false,
              previewButtonKey: _previewButtonKey,
              saveButtonKey: _saveButtonKey,
            ),
          ),
          _buildTutorialOverlay(),
        ],
      ),
      );
    });
  }

  void _preview() {
    showAppModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      builder: (context) {
        return BottomSheetSafeBody(
          child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          maxChildSize: 0.92,
          builder: (_, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: CustomRoutineTheme.cardSurface(context),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ListView(
                  controller: scrollController,
                  primary: false,
                  children: _daysOrder.map((d) {
                    final p = _plans[d.id]!;
                    if (p.items.isEmpty) return const SizedBox.shrink();
                    return Card(
                      elevation: 0,
                      color: CustomRoutineTheme.elevatedSurface(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                            color: CustomRoutineTheme.border(context)),
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.dayName,
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                    color: CustomRoutineTheme.headingText(context))),
                            const SizedBox(height: 6),
                            ...p.items.map((it) => Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      _PreviewThumb(imageUrl: it.pose.imageUrl),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          it.pose.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.lato(
                                            color: CustomRoutineTheme.bodyText(context),
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.teal100,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          '${it.sets} x ${it.seconds}s',
                                          style: GoogleFonts.poppins(
                                              color: CustomRoutineTheme.headingText(context),
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
        );
      },
      );
  }
}

class _StaticTickerProvider implements TickerProvider {
  const _StaticTickerProvider();

  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

class _PreviewThumb extends StatelessWidget {
  const _PreviewThumb({required this.imageUrl});
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(10);
    const double w = 48, h = 48;

    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: CustomRoutineTheme.accentSurface(context),
          borderRadius: border,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.image,
          color: CustomRoutineTheme.primaryTeal(context),
          size: 18,
        ),
      );
    }

    return ClipRRect(
      borderRadius: border,
      child: Image.network(
        imageUrl!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            color: CustomRoutineTheme.accentSurface(context),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: CustomRoutineTheme.primaryTeal(context),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stack) {
          return Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CustomRoutineTheme.accentSurface(context),
              borderRadius: border,
            ),
            child: Icon(Icons.broken_image_outlined,
                color: CustomRoutineTheme.subtleText(context),
                size: 18),
          );
        },
      ),
    );
  }
}
