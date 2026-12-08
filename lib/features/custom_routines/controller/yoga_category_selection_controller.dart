import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../widgets/yoga_models.dart';

class YogaCategorySelectionController extends GetxController
    with GetTickerProviderStateMixin {
  // Tab and Page Controllers
  late TabController tabController;
  late PageController pageController;

  // State
  final RxInt currentIndex = 0.obs;
  final RxBool isDirty = false.obs;
  final RxBool isProgrammaticJump = false.obs;

  // Day Plans
  late final Map<int, DayPlan> plans;
  late final List<SelectDaysEntity> daysOrder;

  // Tutorial State
  final RxBool showTutorial = false.obs;
  final RxInt tutorialStep = 0.obs;

  // Tutorial Keys
  final GlobalKey addDaysButtonKey = GlobalKey();
  final GlobalKey tabsKey = GlobalKey();
  final GlobalKey addYogaButtonKey = GlobalKey();
  final GlobalKey removeDayButtonKey = GlobalKey();
  final GlobalKey previewButtonKey = GlobalKey();
  final GlobalKey saveButtonKey = GlobalKey();

  // Categories Future
  Rx<Future<List<YogaCategory>>?> categoriesFuture =
      Rx<Future<List<YogaCategory>>?>(null);

  // Cache for yoga poses by category
  final RxMap<int, List<YogaPose>> categoryYogasCache =
      <int, List<YogaPose>>{}.obs;

  void initialize({
    required List<SelectDaysEntity> selectedDays,
    required Function(List<SelectDaysEntity>) loadSavedRoutineCallback,
    required Future<List<YogaCategory>> Function() fetchCategoriesCallback,
    required bool hasSeenTutorial,
  }) {
    daysOrder = selectedDays.toList()..sort((a, b) => a.id.compareTo(b.id));
    plans = {for (final d in daysOrder) d.id: DayPlan(day: d)};

    tabController = TabController(length: daysOrder.length, vsync: this);
    pageController = PageController();

    categoriesFuture.value = fetchCategoriesCallback();

    // Load saved routine
    loadSavedRoutineCallback(daysOrder);

    // Show tutorial on first visit
    if (!hasSeenTutorial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showTutorial.value = true;
      });
    }
  }

  void markDirty() {
    if (!isDirty.value) {
      isDirty.value = true;
    }
  }

  void jumpToTab(int newIndex) {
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
    jumpToTab(tappedIndex);
  }

  void onPageChanged(int page) {
    if (isProgrammaticJump.value) return;
    jumpToTab(page);
  }

  void addNewDays(List<SelectDaysEntity> newDays) {
    // Add new days to the list
    daysOrder.addAll(newDays);
    daysOrder.sort((a, b) => a.id.compareTo(b.id));

    // Create plans for new days
    for (final day in newDays) {
      plans[day.id] = DayPlan(day: day);
    }

    // Find the index of the first newly added day in the sorted list
    final firstNewDayId = newDays.first.id;
    final newDayIndex = daysOrder.indexWhere((d) => d.id == firstNewDayId);
    final targetIndex = newDayIndex >= 0 ? newDayIndex : 0;

    // Dispose old controllers
    tabController.dispose();
    pageController.dispose();

    // Create new controllers with updated length, set to first new day
    tabController = TabController(
      length: daysOrder.length,
      vsync: this,
      initialIndex: targetIndex,
    );
    pageController = PageController(initialPage: targetIndex);

    // Set the index to the first newly added day
    currentIndex.value = targetIndex;

    // Jump to the new day's page after the widget rebuilds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pageController.hasClients) {
        pageController.jumpToPage(targetIndex);
        tabController.animateTo(targetIndex);
      }
    });

    update();
  }

  void removeDay(SelectDaysEntity day) {
    // Remove the day
    daysOrder.remove(day);
    plans.remove(day.id);
    markDirty();

    // Dispose old controllers
    final oldIndex = currentIndex.value;
    tabController.dispose();
    pageController.dispose();

    // Create new controllers with updated length
    tabController = TabController(length: daysOrder.length, vsync: this);
    final safeIndex =
        oldIndex >= daysOrder.length ? daysOrder.length - 1 : oldIndex;
    pageController = PageController(initialPage: safeIndex);
    currentIndex.value = safeIndex;

    update();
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
  }

  List<int> buildSelectedDayIdsPayload() {
    return daysOrder.map((d) => d.id).toList();
  }

  Map<String, List<Map<String, dynamic>>> buildYogaMetadataPayload() {
    final Map<String, List<Map<String, dynamic>>> meta = {};

    // Use ordinal position (1, 2, 3...) instead of day ID for metadata keys
    // This ensures sequential day keys that the home screen expects: day 1, day 2, day 3
    // Previously used 'day ${d.id}${d.id}' which created keys like day 22, day 33, day 55
    // causing wrong yoga counts in edit mode (all days showing same count)
    for (int i = 0; i < daysOrder.length; i++) {
      final d = daysOrder[i];
      final items = plans[d.id]!.items;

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

  int get totalSelected {
    return plans.values.fold<int>(0, (sum, p) => sum + p.items.length);
  }

  List<String> getEmptyDays() {
    final emptyDays = <String>[];
    for (final d in daysOrder) {
      if (plans[d.id]!.items.isEmpty) {
        emptyDays.add(d.dayName);
      }
    }
    return emptyDays;
  }

  bool validateSetsAndSeconds() {
    final allItems = plans.values.expand((p) => p.items).toList();

    for (final it in allItems) {
      final sets = int.tryParse(it.setsCtrl.text) ?? 0;
      final secs = int.tryParse(it.secsCtrl.text) ?? 0;
      if (sets < 1 || sets > 99 || secs < 5 || secs > 600) {
        return false;
      }
    }
    return true;
  }

  @override
  void onClose() {
    tabController.dispose();
    pageController.dispose();
    super.onClose();
  }
}
