import 'package:get/get.dart';

import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/org/org_membership_prefs.dart';
import '../../../leaderboard/bindings/leaderboard_bindings.dart';
import '../../../leaderboard/services/leaderboard_service.dart';

/// Resolves the signed-in user's rank on today's yoga leaderboard.
abstract final class HomeLeaderboardRankHelper {
  static String? _currentUserId() {
    final p = Globals.sharedPreferences;
    return p.getString('user_id') ??
        p.getString('userId') ??
        p.getString('email');
  }

  static int? rankFromRows(List<Map<String, dynamic>> rows) {
    final uid = _currentUserId();
    if (uid == null || uid.isEmpty) return null;
    for (final row in rows) {
      if (row['userId']?.toString() == uid) {
        return (row['rank'] as num?)?.toInt();
      }
    }
    return null;
  }

  static Future<int?> todayRank({bool allowNetwork = true}) async {
    if (!Get.isRegistered<APIClient>()) return null;
    LeaderboardBindings.ensureRegistered();
    final service = Get.find<LeaderboardService>();
    final scope = OrgMembershipPrefs.leaderboardScope;
    final dayKey = TimezoneUtils.localDateString();
    final tz = TimezoneUtils.deviceTz();

    final cached = service.readCachedLeaderboard(dayKey, scope);
    if (cached != null && cached.isNotEmpty) {
      final fromCache = rankFromRows(cached);
      if (fromCache != null) return fromCache;
    }

    if (!allowNetwork) return null;

    try {
      final result = await service.fetchDailyLeaderboard(
        scope: scope,
        tz: tz,
        date: dayKey,
      );
      return rankFromRows(result.rows);
    } catch (_) {
      return rankFromRows(cached ?? const []);
    }
  }
}