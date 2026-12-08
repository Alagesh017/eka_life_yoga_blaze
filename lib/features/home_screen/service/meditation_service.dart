import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/config/globals.dart';
import '../controller/home_controller.dart';
import '../model/meditation_model.dart';

class MeditationService extends GetxService {
  static const String _currentSessionKey = 'current_meditation_session';
  static const String _pendingSessionsKey = 'pending_meditation_sessions';
  static const String _cachedWeeklyDataKey = 'cached_meditation_weekly_data';
  static const Uuid _uuid = Uuid();

  static String normalizeDateKey(dynamic raw) {
    if (raw == null) return '';
    final text = raw.toString().trim();
    if (text.isEmpty) return '';
    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      return '${parsed.year}-'
          '${parsed.month.toString().padLeft(2, '0')}-'
          '${parsed.day.toString().padLeft(2, '0')}';
    }
    if (text.length >= 10 && text[4] == '-') {
      return text.substring(0, 10);
    }
    return text;
  }

  /// Cached weekly stats (offline / API fallback).
  static Future<MeditationWeeklyStats?> loadCachedWeeklyStats() =>
      _getCachedWeeklyData();

  static APIClient _api() {
    if (Get.isRegistered<APIClient>()) return Get.find<APIClient>();
    return APIClient(tokenStorage: TokenStorage());
  }

  /// Save session with offline support
  /// If offline: saves to local JSON queue
  /// If online: syncs to backend immediately
  static Future<void> saveSession(MeditationSession session) async {
    try {
      // Check connectivity
      final connectivity = Connectivity();
      final result = await connectivity.checkConnectivity();
      final isOnline = result != ConnectivityResult.none;

      if (isOnline) {
        // Try to sync to backend
        try {
          final api = _api();
          final response = await api.post(
            RequestObject(
              uri: URIConstants.meditationSessions,
              payload: session.toJson(),
            ),
            protected: true,
          );

          if (response['success'] == true) {
            // Successfully saved to backend, clear current session
            await clearCurrentSession();
            await clearCachedWeeklyData();
            await _syncPendingSessions();
            await _refreshHomeDashboardIfNeeded();
          } else {
            throw Exception('Backend save failed');
          }
        } catch (e) {
          // Backend sync failed, save offline instead
          await _savePendingSession(session);
          await clearCurrentSession();
        }
      } else {
        // Offline - save to local queue
        await _savePendingSession(session);
        await clearCurrentSession();
      }
    } catch (e) {
      throw Exception('Failed to save meditation session: $e');
    }
  }

  /// Save session to local pending queue (offline)
  static Future<void> _savePendingSession(MeditationSession session) async {
    try {
      final pending = await _getPendingSessions();
      pending.add(session);

      final jsonList = pending.map((s) => s.toJson()).toList();
      await Globals.sharedPreferences.setString(
        _pendingSessionsKey,
        jsonEncode(jsonList),
      );
    } catch (e) {
      // Ignore local queue write failures; caller handles fallback behavior.
    }
  }

  /// Get all pending (unsync'd) sessions
  static Future<List<MeditationSession>> _getPendingSessions() async {
    try {
      final jsonStr = Globals.sharedPreferences.getString(_pendingSessionsKey);
      if (jsonStr == null || jsonStr.isEmpty) return [];

      final jsonList = jsonDecode(jsonStr) as List;
      return jsonList
          .map((json) =>
              MeditationSession.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Sync all pending sessions to backend
  static Future<void> _syncPendingSessions() async {
    try {
      final pending = await _getPendingSessions();
      if (pending.isEmpty) return;

      final api = _api();
      int synced = 0;

      for (final session in pending) {
        try {
          final response = await api.post(
            RequestObject(
              uri: URIConstants.meditationSessions,
              payload: session.toJson(),
            ),
            protected: true,
          );

          if (response['success'] == true) {
            synced++;
          }
        } catch (e) {
          // Keep trying the rest of pending sessions.
        }
      }

      if (synced > 0) {
        // Clear synced sessions from pending queue
        final remaining = pending.skip(synced).toList();
        if (remaining.isEmpty) {
          await Globals.sharedPreferences.remove(_pendingSessionsKey);
        } else {
          final jsonList = remaining.map((s) => s.toJson()).toList();
          await Globals.sharedPreferences.setString(
            _pendingSessionsKey,
            jsonEncode(jsonList),
          );
        }
      }
    } catch (e) {
      // Ignore sync failures; pending queue remains for next retry.
    }
  }

  /// Get pending session count (for UI indication)
  static Future<int> getPendingSessionCount() async {
    final pending = await _getPendingSessions();
    return pending.length;
  }

  static Future<List<MeditationSession>> getAllSessions() async {
    try {
      final api = _api();
      final response = await api.get(
        const RequestObject(uri: URIConstants.meditationSessions),
        protected: true,
      );

      if (response['success'] == true) {
        final sessionsData = response['sessions'] as List;
        return sessionsData
            .map((session) =>
                MeditationSession.fromJson(session as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<MeditationSession>> getSessionsForDate(
      DateTime date) async {
    try {
      final api = _api();
      final dateString =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final response = await api.get(
        RequestObject(
          uri: '${URIConstants.meditationSessions}?date=$dateString',
        ),
        protected: true,
      );

      if (response['success'] == true) {
        final sessionsData = response['sessions'] as List;
        return sessionsData
            .map((session) =>
                MeditationSession.fromJson(session as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<MeditationSession>> getSessionsForDateRange(
      DateTime start, DateTime end) async {
    try {
      final api = _api();
      final startDateString =
          '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';
      final endDateString =
          '${end.year}-${end.month.toString().padLeft(2, '0')}-${end.day.toString().padLeft(2, '0')}';

      final response = await api.get(
        RequestObject(
          uri:
              '${URIConstants.meditationSessions}?start_date=$startDateString&end_date=$endDateString',
        ),
        protected: true,
      );

      if (response['success'] == true) {
        final sessionsData = response['sessions'] as List;
        return sessionsData
            .map((session) =>
                MeditationSession.fromJson(session as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<MeditationSession?> getCurrentSession() async {
    try {
      // For current session, we'll use SharedPreferences temporarily
      final jsonString =
          Globals.sharedPreferences.getString(_currentSessionKey);
      if (jsonString == null) return null;

      final jsonData = jsonDecode(jsonString) as Map<String, dynamic>;
      return MeditationSession.fromJson(jsonData);
    } catch (e) {
      return null;
    }
  }

  static Future<void> startSession({
    required String meditationType,
    required String meditationTitle,
    Map<String, dynamic>? sessionData,
  }) async {
    final session = MeditationSession(
      id: _uuid.v4(),
      meditationType: meditationType,
      meditationTitle: meditationTitle,
      startTime: DateTime.now(),
      endTime: DateTime.now(),
      durationSeconds: 0,
      completedCycles: 0,
      sessionData: sessionData ?? {},
    );

    // Store current session locally (temporary)
    await Globals.sharedPreferences
        .setString(_currentSessionKey, jsonEncode(session.toJson()));
  }

  static Future<void> updateCurrentSession({
    int? completedCycles,
    Map<String, dynamic>? sessionData,
  }) async {
    final currentSession = await getCurrentSession();
    if (currentSession == null) return;

    final updatedSession = currentSession.copyWith(
      completedCycles: completedCycles,
      sessionData: sessionData,
    );

    // Update stored current session
    await Globals.sharedPreferences
        .setString(_currentSessionKey, jsonEncode(updatedSession.toJson()));
  }

  static Future<MeditationSession?> completeSession() async {
    final currentSession = await getCurrentSession();
    if (currentSession == null) return null;

    final endTime = DateTime.now();
    final durationSeconds =
        endTime.difference(currentSession.startTime).inSeconds;

    final completedSession = currentSession.copyWith(
      endTime: endTime,
      durationSeconds: durationSeconds,
    );

    // Save to backend
    await saveSession(completedSession);

    return completedSession;
  }

  static Future<void> clearCurrentSession() async {
    await Globals.sharedPreferences.remove(_currentSessionKey);
  }

  static Future<void> deleteSession(String sessionId) async {
    try {
      final api = _api();
      final response = await api.delete(
        RequestObject(uri: URIConstants.deleteMeditationSession(sessionId)),
        protected: true,
      );

      if (response['success'] != true) {
        throw Exception('Failed to delete meditation session');
      }
    } catch (e) {
      throw Exception('Failed to delete meditation session: $e');
    }
  }

  static Future<Map<String, dynamic>> getStatsSummary() async {
    try {
      final api = _api();
      final response = await api.get(
        const RequestObject(uri: URIConstants.meditationStats),
        protected: true,
      );

      if (response['success'] == true) {
        return response['stats'] as Map<String, dynamic>;
      }

      // Return empty stats if API call fails
      return {
        'totalSessions': 0,
        'totalDurationSeconds': 0,
        'sessionsByType': {},
        'lastSessionDate': null,
        'averageSessionDuration': 0,
        'totalDaysPracticed': 0,
      };
    } catch (e) {
      // Return empty stats on error
      return {
        'totalSessions': 0,
        'totalDurationSeconds': 0,
        'sessionsByType': {},
        'lastSessionDate': null,
        'averageSessionDuration': 0,
        'totalDaysPracticed': 0,
      };
    }
  }

  static Future<Map<String, MeditationDayData>>
      getAllSessionsGroupedByDate() async {
    try {
      final sessions = await getAllSessions();
      final Map<String, MeditationDayData> groupedSessions = {};

      for (final session in sessions) {
        final dateKey = session.dateKey;

        if (groupedSessions.containsKey(dateKey)) {
          final existingDayData = groupedSessions[dateKey]!;
          groupedSessions[dateKey] = existingDayData.copyWith(
            sessions: [...existingDayData.sessions, session],
            totalSessions: existingDayData.totalSessions + 1,
            totalDurationSeconds:
                existingDayData.totalDurationSeconds + session.durationSeconds,
          );
        } else {
          groupedSessions[dateKey] = MeditationDayData(
            date: dateKey,
            sessions: [session],
            totalDurationSeconds: session.durationSeconds,
            totalSessions: 1,
          );
        }
      }

      return groupedSessions;
    } catch (e) {
      return {};
    }
  }

  static Future<void> clearAllData() async {
    // This would require a backend endpoint to clear all user's meditation data
    // For now, just clear current session
    await clearCurrentSession();
  }

  /// Manually trigger sync of pending sessions (call when connectivity restored)
  static Future<void> syncPendingData() async {
    await _syncPendingSessions();
  }

  /// Check if there are unsync'd sessions waiting
  static Future<bool> hasPendingData() async {
    final count = await getPendingSessionCount();
    return count > 0;
  }

  /// Clear all pending data (use carefully!)
  static Future<void> clearPendingData() async {
    try {
      await Globals.sharedPreferences.remove(_pendingSessionsKey);
    } catch (e) {
      // Ignore cache clear errors.
    }
  }

  /// Get list of pending sessions for debugging/review
  static Future<List<MeditationSession>> getPendingSessionsList() async {
    return await _getPendingSessions();
  }

  /// Weekly stats plus per-session rows for the activity review screen.
  static Future<({
    MeditationWeeklyStats weekly,
    List<MeditationSession> sessions,
  })?> getActivityReview({DateTime? weekStart}) async {
    try {
      final api = _api();
      final String uri = weekStart != null
          ? '${URIConstants.meditationActivityReview}?week_start=${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}'
          : URIConstants.meditationActivityReview;

      final response = await api.get(
        RequestObject(uri: uri),
        protected: true,
      );

      if (response['success'] != true) return null;

      final weekly = await getWeeklyStats(weekStart: weekStart);

      final sessionsRaw = response['sessions'];
      final sessions = <MeditationSession>[];
      if (sessionsRaw is List) {
        for (final row in sessionsRaw) {
          if (row is Map) {
            sessions.add(
              MeditationSession.fromJson(Map<String, dynamic>.from(row)),
            );
          }
        }
      }

      return (weekly: weekly, sessions: sessions);
    } catch (_) {
      return null;
    }
  }

  /// Get weekly aggregated meditation data for current week
  static Future<MeditationWeeklyStats> getWeeklyStats(
      {DateTime? weekStart}) async {
    try {
      // Check connectivity
      final connectivity = Connectivity();
      await connectivity.checkConnectivity();

      final api = _api();

      final String uri = weekStart != null
          ? '${URIConstants.meditationWeeklyStats}?week_start=${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}'
          : URIConstants.meditationWeeklyStats;

      final response = await api.get(
        RequestObject(uri: uri),
        protected: true,
      );

      if (response['success'] == true) {
        final weeklyData = response['weeklyStats'] as Map<String, dynamic>;

        // Convert daily data from Map to List
        final Map<String, dynamic> dailyMap =
            weeklyData['daily'] as Map<String, dynamic>;
        final dailyData = dailyMap.values.map((day) {
          final dayMap = Map<String, dynamic>.from(day as Map);
          final dateKey = normalizeDateKey(dayMap['date']);
          final sessionsRaw = dayMap['sessions'];
          final sessions = sessionsRaw is List
              ? sessionsRaw.map((sessionRaw) {
                  final Map<String, dynamic> s =
                      Map<String, dynamic>.from(sessionRaw as Map);
                  final duration = (s['duration'] as num?)?.toInt() ??
                      (s['durationSeconds'] as num?)?.toInt() ??
                      0;
                  return MeditationSession(
                    id: s['id']?.toString() ?? '',
                    meditationType: s['type'] as String? ?? 'General',
                    meditationTitle: s['title'] as String? ?? 'Meditation',
                    startTime: DateTime.tryParse(dateKey) ?? DateTime.now(),
                    endTime: DateTime.tryParse(dateKey) ?? DateTime.now(),
                    durationSeconds: duration,
                    completedCycles: (s['cycles'] as num?)?.toInt() ?? 0,
                    sessionData: {},
                  );
                }).toList()
              : <MeditationSession>[];

          var totalDuration = (dayMap['total_duration'] as num?)?.toInt() ??
              (dayMap['totalDurationSeconds'] as num?)?.toInt() ??
              (dayMap['duration'] as num?)?.toInt() ??
              0;
          if (totalDuration <= 0 && sessions.isNotEmpty) {
            totalDuration = sessions.fold<int>(
              0,
              (sum, s) => sum + s.durationSeconds,
            );
          }

          return MeditationDayData(
            date: dateKey,
            sessions: sessions,
            totalDurationSeconds: totalDuration,
            totalSessions: (dayMap['count'] as num?)?.toInt() ??
                sessions.length,
          );
        }).toList();

        final stats = MeditationWeeklyStats(
          weekStart: DateTime.parse(weeklyData['week_start'] as String),
          weekEnd: DateTime.parse(weeklyData['week_end'] as String),
          totalSessions: weeklyData['total'] as int? ?? 0,
          totalDurationSeconds: weeklyData['duration'] as int? ?? 0,
          sessionsByType:
              Map<String, int>.from(weeklyData['by_type'] as Map? ?? {}),
          dailyData: dailyData,
        );

        // Cache the weekly data for offline use
        final mergedStats = await _mergePendingSessionsIntoWeekly(stats);
        await _cacheWeeklyData(mergedStats);
        return mergedStats;
      }

      // Return empty stats if API call fails
      final now = weekStart ?? DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));

      return MeditationWeeklyStats(
        weekStart: startOfWeek,
        weekEnd: endOfWeek,
        totalSessions: 0,
        totalDurationSeconds: 0,
        sessionsByType: {},
        dailyData: [],
      );
    } catch (e) {
      // Try to return cached data if available
      final cached = await _getCachedWeeklyData();
      if (cached != null) {
        return _mergePendingSessionsIntoWeekly(cached);
      }

      // Return empty stats if no cache available
      final now = weekStart ?? DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));

      final emptyStats = MeditationWeeklyStats(
        weekStart: startOfWeek,
        weekEnd: endOfWeek,
        totalSessions: 0,
        totalDurationSeconds: 0,
        sessionsByType: {},
        dailyData: [],
      );
      return _mergePendingSessionsIntoWeekly(emptyStats);
    }
  }

  static Future<MeditationWeeklyStats> _mergePendingSessionsIntoWeekly(
    MeditationWeeklyStats base,
  ) async {
    final pending = await _getPendingSessions();
    if (pending.isEmpty) return base;

    final dailyByDate = <String, MeditationDayData>{
      for (final day in base.dailyData) day.date: day,
    };
    final byType = Map<String, int>.from(base.sessionsByType);
    var totalSessions = base.totalSessions;
    var totalDurationSeconds = base.totalDurationSeconds;

    for (final session in pending) {
      if (session.durationSeconds <= 0) continue;
      final sessionDay = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      final start = DateTime(
        base.weekStart.year,
        base.weekStart.month,
        base.weekStart.day,
      );
      final end = DateTime(
        base.weekEnd.year,
        base.weekEnd.month,
        base.weekEnd.day,
      );
      if (sessionDay.isBefore(start) || sessionDay.isAfter(end)) continue;

      final dateKey = session.dateKey;
      final existing = dailyByDate[dateKey];
      if (existing == null) {
        dailyByDate[dateKey] = MeditationDayData(
          date: dateKey,
          sessions: [session],
          totalDurationSeconds: session.durationSeconds,
          totalSessions: 1,
        );
      } else {
        final alreadyIncluded =
            existing.sessions.any((s) => s.id == session.id);
        if (alreadyIncluded) continue;
        dailyByDate[dateKey] = existing.copyWith(
          sessions: [...existing.sessions, session],
          totalDurationSeconds:
              existing.totalDurationSeconds + session.durationSeconds,
          totalSessions: existing.totalSessions + 1,
        );
      }

      totalSessions++;
      totalDurationSeconds += session.durationSeconds;
      final type = session.meditationType.isNotEmpty
          ? session.meditationType
          : 'General';
      byType[type] = (byType[type] ?? 0) + 1;
    }

    final dailyData = dailyByDate.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return MeditationWeeklyStats(
      weekStart: base.weekStart,
      weekEnd: base.weekEnd,
      totalSessions: totalSessions,
      totalDurationSeconds: totalDurationSeconds,
      sessionsByType: byType,
      dailyData: dailyData,
    );
  }

  /// Cache weekly stats locally
  static Future<void> _cacheWeeklyData(MeditationWeeklyStats stats) async {
    try {
      final json = {
        'weekStart': stats.weekStart.toIso8601String(),
        'weekEnd': stats.weekEnd.toIso8601String(),
        'totalSessions': stats.totalSessions,
        'totalDurationSeconds': stats.totalDurationSeconds,
        'sessionsByType': stats.sessionsByType,
        'dailyData': stats.dailyData
            .map((day) => {
                  'date': day.date,
                  'totalDurationSeconds': day.totalDurationSeconds,
                  'totalSessions': day.totalSessions,
                  'sessions': day.sessions.map((s) => s.toJson()).toList(),
                })
            .toList(),
      };

      await Globals.sharedPreferences.setString(
        _cachedWeeklyDataKey,
        jsonEncode(json),
      );
    } catch (e) {
      // Ignore cache write errors.
    }
  }

  /// Retrieve cached weekly stats
  static Future<MeditationWeeklyStats?> _getCachedWeeklyData() async {
    try {
      final jsonStr = Globals.sharedPreferences.getString(_cachedWeeklyDataKey);
      if (jsonStr == null || jsonStr.isEmpty) return null;

      final json = jsonDecode(jsonStr) as Map<String, dynamic>;

      final dailyData = (json['dailyData'] as List)
          .map((day) => MeditationDayData(
                date: day['date'] as String,
                sessions: (day['sessions'] as List)
                    .map((session) => MeditationSession.fromJson(
                        session as Map<String, dynamic>))
                    .toList(),
                totalDurationSeconds: day['totalDurationSeconds'] as int,
                totalSessions: day['totalSessions'] as int,
              ))
          .toList();

      return MeditationWeeklyStats(
        weekStart: DateTime.parse(json['weekStart'] as String),
        weekEnd: DateTime.parse(json['weekEnd'] as String),
        totalSessions: json['totalSessions'] as int,
        totalDurationSeconds: json['totalDurationSeconds'] as int,
        sessionsByType: Map<String, int>.from(json['sessionsByType']),
        dailyData: dailyData,
      );
    } catch (e) {
      return null;
    }
  }

  static Future<void> _refreshHomeDashboardIfNeeded() async {
    if (!Get.isRegistered<HomeController>()) return;
    await HomeController.to.refreshOnHomeVisible(force: true);
  }

  /// Clear cached weekly data
  static Future<void> clearCachedWeeklyData() async {
    try {
      await Globals.sharedPreferences.remove(_cachedWeeklyDataKey);
    } catch (e) {
      // Ignore cache clear errors.
    }
  }

  /// Fetch meditation features available for the current user's plan.
  /// Returns a map like { 'deep_belly_breathing': true, 'box_breathing': false, ... }
  static Future<Map<String, dynamic>> fetchAvailableMeditations() async {
    try {
      final api = _api();
      final response = await api.get(
        const RequestObject(uri: URIConstants.availableMeditations),
        protected: true,
      );

      if (response['status'] == 'success') {
        final features = response['meditation_features'] as Map<String, dynamic>?;
        return features ?? <String, dynamic>{};
      }
      return <String, dynamic>{};
    } catch (e) {
      // On error, return empty map — caller should treat locked as safe default
      return <String, dynamic>{};
    }
  }
}
