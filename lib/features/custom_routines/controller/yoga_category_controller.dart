import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/core/config/globals.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../service/custom_routine_service.dart';

// Models from yoga_models.dart
class YogaCategory {
  final int categoryId;
  final String categoryName;
  final String? categoryImage;

  YogaCategory({
    required this.categoryId,
    required this.categoryName,
    this.categoryImage,
  });

  factory YogaCategory.fromJson(Map<String, dynamic> json) {
    return YogaCategory(
      categoryId: json['category_id'] as int,
      categoryName: json['category_name'] as String,
      categoryImage: json['category_image'] as String?,
    );
  }
}

class YogaPose {
  final int poseId;
  final String poseName;
  final String? poseImage;

  YogaPose({
    required this.poseId,
    required this.poseName,
    this.poseImage,
  });

  factory YogaPose.fromJson(Map<String, dynamic> json) {
    return YogaPose(
      poseId: json['yoga_pose_id'] as int,
      poseName: json['yoga_pose_name'] as String,
      poseImage: json['yoga_image'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'yoga_pose_id': poseId,
        'yoga_pose_name': poseName,
        'yoga_image': poseImage,
      };
}

class DayPlan {
  final SelectDaysEntity day;
  final List<YogaPose> poses;

  DayPlan({required this.day, List<YogaPose>? poses}) : poses = poses ?? [];

  Map<String, dynamic> toJson() => {
        'day_id': day.id,
        'yoga_poses': poses.map((p) => p.toJson()).toList(),
      };
}

class YogaCategoryController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final CustomRoutineService customRoutineService = Get.find();
  final DateFormat df = DateFormat('yyyy-MM-dd');

  // Observable state
  final RxMap<int, DayPlan> plans = <int, DayPlan>{}.obs;
  final RxList<SelectDaysEntity> daysOrder = <SelectDaysEntity>[].obs;
  final RxInt currentIndex = 0.obs;
  final RxBool isProgrammaticJump = false.obs;
  final RxBool isDirty = false.obs;
  final Rxn<Future<List<YogaCategory>>> categoriesFuture =
      Rxn<Future<List<YogaCategory>>>();

  late TabController tabController;
  late PageController pageController;
  bool _isInitialized = false;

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
    required TickerProvider vsync,
  }) {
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

    tabController = TabController(length: daysOrder.length, vsync: vsync);
    pageController = PageController();
    categoriesFuture.value = customRoutineService.fetchCategories();

    _isInitialized = true;
    loadSavedRoutine();
  }

  void markDirty() {
    if (!isDirty.value) isDirty.value = true;
  }

  Future<void> loadSavedRoutine() async {
    final raw = Globals.sharedPreferences.getString("data");
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = json.decode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final savedRoutineId = decoded['routine_id'];
      if (savedRoutineId != routineId) return;

      final daysData = decoded['days'];
      if (daysData is! List) return;

      for (final dayMap in daysData) {
        if (dayMap is! Map<String, dynamic>) continue;
        final dayId = dayMap['day_id'];
        if (dayId is! int) continue;

        final posesData = dayMap['yoga_poses'];
        if (posesData is! List) continue;

        final poses = <YogaPose>[];
        for (final poseMap in posesData) {
          if (poseMap is! Map<String, dynamic>) continue;
          try {
            poses.add(YogaPose.fromJson(poseMap));
          } catch (_) {
            continue;
          }
        }

        if (plans.containsKey(dayId)) {
          plans[dayId]!.poses.clear();
          plans[dayId]!.poses.addAll(poses);
        }
      }
      plans.refresh();
    } catch (e) {
      debugPrint('Error loading saved routine: $e');
    }
  }

  Future<void> saveRoutine() async {
    final payload = {
      'routine_id': routineId,
      'days': plans.values.map((p) => p.toJson()).toList(),
    };

    try {
      await Globals.sharedPreferences.setString("data", json.encode(payload));
    } catch (e) {
      debugPrint('Error saving routine: $e');
    }
  }

  void addPose(int dayId, YogaPose pose) {
    if (plans.containsKey(dayId)) {
      if (!plans[dayId]!.poses.any((p) => p.poseId == pose.poseId)) {
        plans[dayId]!.poses.add(pose);
        plans.refresh();
        markDirty();
        saveRoutine();
      }
    }
  }

  void removePose(int dayId, int poseId) {
    if (plans.containsKey(dayId)) {
      plans[dayId]!.poses.removeWhere((p) => p.poseId == poseId);
      plans.refresh();
      markDirty();
      saveRoutine();
    }
  }

  void onTabChanged(int index) {
    if (isProgrammaticJump.value) {
      isProgrammaticJump.value = false;
      return;
    }
    isProgrammaticJump.value = true;
    pageController.jumpToPage(index);
    currentIndex.value = index;
  }

  void onPageChanged(int index) {
    if (isProgrammaticJump.value) {
      isProgrammaticJump.value = false;
      return;
    }
    isProgrammaticJump.value = true;
    tabController.animateTo(index);
    currentIndex.value = index;
  }

  Future<bool> handleBackPress(BuildContext context) async {
    if (!isDirty.value) return true;

    final confirm = await _showDiscardDialog(context);
    if (confirm == true) {
      await Globals.sharedPreferences.remove("data");
      return true;
    }
    return false;
  }

  Future<bool?> _showDiscardDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard Changes?'),
        content: const Text(
            'You have unsaved changes. Do you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }

  /// Navigate to My Routines page after update
  void navigateToMyRoutinesAfterUpdate(BuildContext context) {
    if (!context.mounted) {
      return;
    }
    final reloadToken = DateTime.now().millisecondsSinceEpoch.toString();
    
    context.go('${Routes.yogaHome}?reload=$reloadToken&tab=4');
  }

  /// Navigate to My Routines page after setting as active
  void navigateToMyRoutinesAfterActivation(BuildContext context) {
    if (!context.mounted) {
      return;
    }
    final reloadToken = DateTime.now().millisecondsSinceEpoch.toString();
    
    context.go('${Routes.yogaHome}?reload=$reloadToken&tab=4');
  }

  /// Navigate to My Routines page (general purpose)
  void navigateToMyRoutines(BuildContext context) {
    if (!context.mounted) {
      return;
    }
    final reloadToken = DateTime.now().millisecondsSinceEpoch.toString();
    context.go('${Routes.yogaHome}?reload=$reloadToken&tab=4');
  }

  @override
  void onClose() {
    if (_isInitialized) {
      tabController.dispose();
      pageController.dispose();
    }
    super.onClose();
  }
}
