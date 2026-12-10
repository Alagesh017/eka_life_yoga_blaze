import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../step_counter_engine.dart';

/// On-demand walk tracking (separate from automatic all-day step total).
class StepWalkSessionKeys {
  static const date = 'sc_walk_session_date';
  static const active = 'sc_walk_session_active';
  static const baselineSteps = 'sc_walk_session_baseline';
  static const trackedTotalToday = 'sc_walk_tracked_total_today';
  static const sessionsJson = 'sc_walk_sessions_json';
}

class WalkSessionRecord {
  const WalkSessionRecord({
    required this.steps,
    required this.startedAt,
    required this.endedAt,
  });

  final int steps;
  final DateTime startedAt;
  final DateTime endedAt;

  Map<String, dynamic> toJson() => {
        'steps': steps,
        'started_at': startedAt.toIso8601String(),
        'ended_at': endedAt.toIso8601String(),
      };

  static WalkSessionRecord fromJson(Map<String, dynamic> json) {
    return WalkSessionRecord(
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      startedAt: DateTime.tryParse('${json['started_at']}') ?? DateTime.now(),
      endedAt: DateTime.tryParse('${json['ended_at']}') ?? DateTime.now(),
    );
  }
}

class StepWalkSessionStore {
  StepWalkSessionStore._();

  static Future<void> ensureToday(SharedPreferences prefs) async {
    await prefs.reload();
    final today = StepEngine.todayKey();
    if (prefs.getString(StepWalkSessionKeys.date) != today) {
      await prefs.setString(StepWalkSessionKeys.date, today);
      await prefs.setBool(StepWalkSessionKeys.active, false);
      await prefs.remove(StepWalkSessionKeys.baselineSteps);
      await prefs.setInt(StepWalkSessionKeys.trackedTotalToday, 0);
      await prefs.setString(StepWalkSessionKeys.sessionsJson, '[]');
    }
  }

  static Future<({
    bool active,
    int baseline,
    int trackedTotalToday,
    List<WalkSessionRecord> sessions,
  })> load(SharedPreferences prefs) async {
    await ensureToday(prefs);
    final sessions = _decodeSessions(prefs.getString(StepWalkSessionKeys.sessionsJson));
    return (
      active: prefs.getBool(StepWalkSessionKeys.active) ?? false,
      baseline: prefs.getInt(StepWalkSessionKeys.baselineSteps) ?? 0,
      trackedTotalToday: prefs.getInt(StepWalkSessionKeys.trackedTotalToday) ?? 0,
      sessions: sessions,
    );
  }

  static List<WalkSessionRecord> _decodeSessions(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => WalkSessionRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> startSession(
    SharedPreferences prefs,
    int baselineDisplaySteps,
  ) async {
    await ensureToday(prefs);
    await prefs.setBool(StepWalkSessionKeys.active, true);
    await prefs.setInt(StepWalkSessionKeys.baselineSteps, baselineDisplaySteps);
  }

  static Future<void> stopSession(
    SharedPreferences prefs, {
    required int sessionSteps,
    required DateTime startedAt,
    required DateTime endedAt,
  }) async {
    await ensureToday(prefs);
    final prevTotal = prefs.getInt(StepWalkSessionKeys.trackedTotalToday) ?? 0;
    final nextTotal = prevTotal + sessionSteps;
    final sessions = _decodeSessions(prefs.getString(StepWalkSessionKeys.sessionsJson));
    sessions.add(WalkSessionRecord(
      steps: sessionSteps,
      startedAt: startedAt,
      endedAt: endedAt,
    ));
    await prefs.setBool(StepWalkSessionKeys.active, false);
    await prefs.remove(StepWalkSessionKeys.baselineSteps);
    await prefs.setInt(StepWalkSessionKeys.trackedTotalToday, nextTotal);
    await prefs.setString(
      StepWalkSessionKeys.sessionsJson,
      jsonEncode(sessions.map((s) => s.toJson()).toList()),
    );
  }

  static Future<void> applyRemoteDay({
    required SharedPreferences prefs,
    required int trackedSteps,
    required List<WalkSessionRecord> sessions,
  }) async {
    await ensureToday(prefs);
    if (prefs.getBool(StepWalkSessionKeys.active) == true) return;
    if (trackedSteps > (prefs.getInt(StepWalkSessionKeys.trackedTotalToday) ?? 0)) {
      await prefs.setInt(StepWalkSessionKeys.trackedTotalToday, trackedSteps);
    }
    if (sessions.isNotEmpty) {
      await prefs.setString(
        StepWalkSessionKeys.sessionsJson,
        jsonEncode(sessions.map((s) => s.toJson()).toList()),
      );
    }
  }

  static List<Map<String, dynamic>> sessionsToApi(
    List<WalkSessionRecord> sessions,
  ) =>
      sessions.map((s) => s.toJson()).toList();
}