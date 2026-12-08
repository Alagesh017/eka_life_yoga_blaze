import 'package:get/get.dart';

class HomeState {
  final RxBool isLoading = false.obs;
  final RxBool loadingPrefs = true.obs;

  final RxString userName = ''.obs;
  final RxString userId = ''.obs;

  final RxInt selectedRoutineId = 0.obs;
  final RxString selectedRoutineName = ''.obs;
  final RxString selectedRoutineLevel = ''.obs;

  final RxString dayPreference = ''.obs;
  final RxList<int> selectedDaysList = <int>[].obs;

  final RxList<Map<String, dynamic>> days = <Map<String, dynamic>>[].obs;

  final RxList<int> userDayPrefs = <int>[].obs;

  final RxInt selectedDay = 0.obs;

  final RxList<Map<String, dynamic>> routines = <Map<String, dynamic>>[].obs;

  final RxMap<int, Map<String, dynamic>> routineById =
      <int, Map<String, dynamic>>{}.obs;

  final RxMap<int, Map<String, dynamic>> yogaById =
      <int, Map<String, dynamic>>{}.obs;

  final RxMap<int, List<Map<String, dynamic>>> routinesByDayId =
      <int, List<Map<String, dynamic>>>{}.obs;

  // Dashboard state
  final RxDouble monthlyKcal = 0.0.obs;
  final RxInt monthlyHoldTime = 0.obs;
  final RxList<double> monthlyKcalData = <double>[].obs;
  final RxList<int> monthlyHoldTimeData = <int>[].obs;
  final RxList<String> monthLabels = <String>[].obs;
  // Weekly breakdown for current month (4 weeks)
  final RxList<double> weeklyKcalData = <double>[].obs;
  final RxList<int> weeklyHoldTimeData = <int>[].obs;
  final RxList<String> weekLabels = <String>[].obs;
  final RxBool loadingDashboard = true.obs;

  // Current week stats for mini dashboard
  final RxDouble weeklyKcalBurn = 0.0.obs;
  final RxDouble weeklyYogaKcalBurn = 0.0.obs;
  final RxInt weeklyHoldTime = 0.obs;
  final RxInt weeklyMeditationSeconds = 0.obs;
  final RxInt weeklyStepsTotal = 0.obs;
  final RxBool isLoadingWeeklyStats = false.obs;

  // Daily stats for current week (7 days: Mon-Sun)
  final RxList<double> dailyYogaKcalData =
      <double>[0, 0, 0, 0, 0, 0, 0].obs;
  final RxList<double> dailyStepKcalData =
      <double>[0, 0, 0, 0, 0, 0, 0].obs;
  final RxList<int> dailyStepsData = <int>[0, 0, 0, 0, 0, 0, 0].obs;
  /// Yoga + step calories (used by weekly mini charts).
  final RxList<double> dailyKcalData = <double>[0, 0, 0, 0, 0, 0, 0].obs;
  final RxList<int> dailyHoldTimeData = <int>[0, 0, 0, 0, 0, 0, 0].obs;
  final RxList<int> dailyMeditationSecondsData =
      <int>[0, 0, 0, 0, 0, 0, 0].obs;
  final RxList<DateTime> dailyDates =
      <DateTime>[].obs; // Stores actual dates for each day

  // 4-week stats for monthly report
  final RxList<Map<String, dynamic>> fourWeeksData = <Map<String, dynamic>>[
    {'week': 'Week 1', 'dates': '', 'kcal': 0.0, 'holdTime': 0},
    {'week': 'Week 2', 'dates': '', 'kcal': 0.0, 'holdTime': 0},
    {'week': 'Week 3', 'dates': '', 'kcal': 0.0, 'holdTime': 0},
    {'week': 'Week 4', 'dates': '', 'kcal': 0.0, 'holdTime': 0},
  ].obs;

  // Routine expiry check tracking
  final RxBool hasCheckedExpiry = false.obs;

  // Progress refresh trigger
  final RxInt progressRefreshTrigger = 0.obs;
}
