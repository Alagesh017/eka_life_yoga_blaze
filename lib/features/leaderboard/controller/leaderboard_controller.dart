import 'package:get/get.dart';
import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/org/org_membership_prefs.dart';
import '../services/leaderboard_service.dart';

class LeaderboardController extends GetxController {
  final LeaderboardService service;
  LeaderboardController(this.service);

  final isLoading = true.obs;
  final isRefreshing = false.obs;
  final leaderboardData = <Map<String, dynamic>>[].obs;
  final Rx<String?> currentUserId = Rx<String?>(null);

  final RxString selectedDate = TimezoneUtils.localDateString().obs;
  final RxString selectedTz = TimezoneUtils.deviceTz().obs;
  final RxString boardScope = 'public'.obs;

  String get scopeTitle => boardScope.value == 'org'
      ? 'Team leaderboard'
      : 'Community leaderboard';

  String get scopeSubtitle => boardScope.value == 'org'
      ? 'Rankings among your organization members today'
      : 'Top individuals today (organization accounts excluded)';

  @override
  void onInit() {
    super.onInit();
    boardScope.value = OrgMembershipPrefs.leaderboardScope;
    fetchToday();
  }

  @override
  void onReady() {
    super.onReady();
    // Re-resolve org vs community when opening the screen (prefs may have synced).
    final scope = OrgMembershipPrefs.leaderboardScope;
    if (scope != boardScope.value || leaderboardData.isEmpty) {
      boardScope.value = scope;
      fetchData(silent: leaderboardData.isNotEmpty);
    }
  }

  Future<void> fetchToday({String? tz}) async {
    selectedTz.value =
        (tz != null && tz.isNotEmpty) ? tz : TimezoneUtils.deviceTz();
    selectedDate.value = TimezoneUtils.localDateString();
    boardScope.value = OrgMembershipPrefs.leaderboardScope;
    await fetchData();
  }

  Future<void> refreshFromPull() => fetchData(silent: true);

  Future<void> fetchData({bool silent = false}) async {
    final dayKey = selectedDate.value;
    final scope = OrgMembershipPrefs.leaderboardScope;
    boardScope.value = scope;

    final cached = service.readCachedLeaderboard(dayKey, scope);
    if (cached != null && cached.isNotEmpty) {
      leaderboardData.value = cached;
      isLoading(false);
    } else if (!silent) {
      isLoading(true);
    } else {
      isRefreshing(true);
    }

    try {
      await _loadCurrentUserId();
      final result = await service.fetchDailyLeaderboard(
        scope: scope,
        tz: selectedTz.value,
        date: dayKey,
      );
      boardScope.value = result.scope;
      leaderboardData.value = result.rows;
    } finally {
      isLoading(false);
      isRefreshing(false);
    }
  }

  Future<void> _loadCurrentUserId() async {
    currentUserId.value = Globals.sharedPreferences.getString('user_id');
  }
}
