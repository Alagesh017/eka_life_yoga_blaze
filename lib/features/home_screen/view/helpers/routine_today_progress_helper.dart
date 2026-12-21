import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/core/config/yoga_test_mode.dart';
import '../../../../app/core/config/env_config.dart';
import '../../../../app/core/config/globals.dart';

/// Shared logic for "poses worked out today" — attempted or completed.
class RoutineTodayProgressHelper {
  RoutineTodayProgressHelper._();

  /// Same user id resolution as routine detail / progress APIs.
  static String resolveProgressUserId() {
    return Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('uid') ??
        Globals.sharedPreferences.getString('userId') ??
        '';
  }

  /// A pose counts if the user tried it (has set records) or completed it.
  static bool hasWorkedOut(Map<String, dynamic> yogaRecord) {
    if (yogaRecord['is_completed'] == true) return true;
    if (yogaRecord['completed'] == true) return true;

    final sets = yogaRecord['sets'];
    if (sets is List && sets.isNotEmpty) {
      for (final set in sets) {
        if (set is! Map) continue;
        if (set['is_set_completed'] == true) return true;
        // Any saved set row means the user attempted this pose today.
        if (set.isNotEmpty) return true;
      }
    }

    return false;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse('$value');
  }

  /// Count worked-out poses that belong to today's scheduled routine list.
  static int countWorkedOutPoses({
    required List<Map<String, dynamic>> recordYogas,
    Iterable<int>? scheduledYogaIds,
  }) {
    final scheduled = scheduledYogaIds?.toSet() ?? {};
    final filterBySchedule = scheduled.isNotEmpty;

    var count = 0;
    for (final yoga in recordYogas) {
      final yogaId = _asInt(yoga['yoga_id']);
      if (filterBySchedule) {
        if (yogaId == null || !scheduled.contains(yogaId)) continue;
      }
      if (hasWorkedOut(yoga)) count++;
    }
    return count;
  }

  /// Fully completed poses in today's scheduled list (for header card).
  static int countCompletedScheduledPoses({
    required List<Map<String, dynamic>> scheduledPoses,
    required List<Map<String, dynamic>> recordYogas,
    Map<int, bool>? completionByYogaId,
  }) {
    var count = 0;
    for (final pose in scheduledPoses) {
      if (isPoseFullyDoneForSession(
        scheduledPose: pose,
        recordYogas: recordYogas,
        completionByYogaId: completionByYogaId,
      )) {
        count++;
      }
    }
    return count;
  }

  static Set<int> scheduledYogaIdsFromEntries(
    Iterable<Map<String, dynamic>> entries,
  ) {
    return entries
        .map((y) => _asInt(y['yoga_id']))
        .whereType<int>()
        .toSet();
  }

  static List<Map<String, dynamic>> todayYogaEntriesFromRoutine(
    Map<String, dynamic>? routine,
  ) {
    if (routine == null || routine.isEmpty) return const [];

    final rawGrouped = routine['todays_yoga_data'];
    if (rawGrouped is Map && rawGrouped.isNotEmpty) {
      final entries = <Map<String, dynamic>>[];
      for (final list in rawGrouped.values) {
        if (list is List) {
          entries.addAll(
            list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
          );
        }
      }
      if (entries.isNotEmpty) return entries;
    }

    return const [];
  }

  static String _normalizeDayKey(String s) {
    final withoutNbsp = s.replaceAll('\u00A0', ' ');
    final collapsed = withoutNbsp.replaceAll(RegExp(r'\s+'), ' ');
    return collapsed.trim().toLowerCase();
  }

  static int? _parseDayNumber(String key) {
    final m = RegExp(r'day\s+(\d+)', caseSensitive: false)
        .firstMatch(_normalizeDayKey(key));
    return m != null ? int.tryParse(m.group(1)!) : null;
  }

  static String? _mapToAvailableDayKey(
    Map<String, dynamic> normalizedMeta,
    String wantedNormalizedKey,
  ) {
    if (normalizedMeta.containsKey(wantedNormalizedKey)) {
      return wantedNormalizedKey;
    }
    final nums = normalizedMeta.keys
        .map(_parseDayNumber)
        .whereType<int>()
        .toList()
      ..sort();
    if (nums.isEmpty) return null;
    final w = _parseDayNumber(wantedNormalizedKey) ?? 1;
    final idx = (w - 1) % nums.length;
    return _normalizeDayKey('day ${nums[idx]}');
  }

  /// Reads poses from [yoga_metadata] for [dayKey] (e.g. `day 2`).
  static List<Map<String, dynamic>> yogaEntriesForDayKey(
    Map? metadata, {
    required String? dayKey,
    bool useAllDays = false,
  }) {
    if (metadata == null || metadata.isEmpty) return const [];

    final normalized = <String, dynamic>{};
    metadata.forEach((k, v) {
      normalized[_normalizeDayKey('$k')] = v;
    });

    Iterable<MapEntry<String, dynamic>> entries;
    if (useAllDays || dayKey == null || dayKey.trim().isEmpty) {
      entries = normalized.entries;
    } else {
      final wanted = _normalizeDayKey(dayKey);
      final mapped = _mapToAvailableDayKey(normalized, wanted);
      if (mapped != null && normalized.containsKey(mapped)) {
        entries = [MapEntry(mapped, normalized[mapped])];
      } else {
        entries = const [];
      }
    }

    final out = <Map<String, dynamic>>[];
    for (final e in entries) {
      final value = e.value;
      if (value is! List) continue;
      for (final it in value) {
        if (it is! Map) continue;
        out.add(Map<String, dynamic>.from(it));
      }
    }
    return out;
  }

  static Map<String, List<Map<String, dynamic>>> categoryGroupsFromEntries(
    List<Map<String, dynamic>> entries,
  ) {
    if (entries.isEmpty) return const {};

    final rawGrouped = <String, List<Map<String, dynamic>>>{};
    for (final pose in entries) {
      final category = (pose['category_name'] ??
              pose['category'] ??
              pose['yoga_detail']?['category_name'] ??
              'Poses')
          .toString()
          .trim();
      final key = category.isEmpty ? 'Poses' : category;
      rawGrouped.putIfAbsent(key, () => <Map<String, dynamic>>[]);
      rawGrouped[key]!.add(pose);
    }
    return rawGrouped;
  }

  static ({List<Map<String, dynamic>> yogas, Map<String, List<Map<String, dynamic>>> groups})
      resolveTodayYogas({
    Map<String, dynamic>? routine,
    Map? fallbackMetadata,
    required String dayKey,
  }) {
    var entries = todayYogaEntriesFromRoutine(routine);
    if (entries.isEmpty && routine != null) {
      entries = yogaEntriesForDayKey(
        routine['yoga_metadata_enriched'] as Map? ??
            routine['yoga_metadata'] as Map?,
        dayKey: dayKey,
      );
    }
    if (entries.isEmpty) {
      entries = yogaEntriesForDayKey(fallbackMetadata, dayKey: dayKey);
    }
    if (entries.isEmpty) {
      return (yogas: const [], groups: const {});
    }
    final groups = categoryGroupsFromEntries(entries);
    final resolvedGroups =
        groups.isNotEmpty ? groups : {'Poses': entries};
    return (
      yogas: resolvedGroups.values.expand((poses) => poses).toList(),
      groups: resolvedGroups,
    );
  }

  static String todayDateKey() => TimezoneUtils.localDateString();

  /// Partial-resume attempt counter per pose per local day (normal users).
  static String partialContinueCountPrefsKey(int routineId, int yogaId) {
    return 'yoga_partial_continue_count_${routineId}_${yogaId}_${todayDateKey()}';
  }

  static String _legacyPartialContinueBoolKey(int routineId, int yogaId) {
    return 'yoga_partial_continue_used_${routineId}_${yogaId}_${todayDateKey()}';
  }

  static int maxPartialContinueAttempts() => EnvConfig.yogaPoseRetryAttempts;

  static int partialContinueAttemptsUsed(int routineId, int? yogaId) {
    if (yogaId == null) return 0;
    final prefs = Globals.sharedPreferences;
    final countKey = partialContinueCountPrefsKey(routineId, yogaId);
    if (prefs.containsKey(countKey)) {
      return prefs.getInt(countKey) ?? 0;
    }
    // Legacy single boolean (one continue) → treat as fully used.
    if (prefs.getBool(_legacyPartialContinueBoolKey(routineId, yogaId)) ==
        true) {
      return maxPartialContinueAttempts();
    }
    return 0;
  }

  static bool isPartialContinueExhausted(int routineId, int? yogaId) {
    if (YogaTestMode.enabled) return false;
    return partialContinueAttemptsUsed(routineId, yogaId) >=
        maxPartialContinueAttempts();
  }

  static Future<void> incrementPartialContinueAttempt(
    int routineId,
    int? yogaId,
  ) async {
    if (YogaTestMode.enabled) return;
    if (yogaId == null) return;
    final prefs = Globals.sharedPreferences;
    final countKey = partialContinueCountPrefsKey(routineId, yogaId);
    final next = partialContinueAttemptsUsed(routineId, yogaId) + 1;
    await prefs.setInt(countKey, next);
    await prefs.remove(_legacyPartialContinueBoolKey(routineId, yogaId));
  }

  /// @deprecated Use [incrementPartialContinueAttempt].
  static Future<void> markPartialContinueConsumed(
    int routineId,
    int? yogaId,
  ) async {
    await incrementPartialContinueAttempt(routineId, yogaId);
  }

  static Future<void> clearPartialContinueConsumed(
    int routineId,
    int? yogaId,
  ) async {
    if (yogaId == null) return;
    final prefs = Globals.sharedPreferences;
    await prefs.remove(partialContinueCountPrefsKey(routineId, yogaId));
    await prefs.remove(_legacyPartialContinueBoolKey(routineId, yogaId));
  }

  static String poseDisplayName(Map<String, dynamic> yoga) {
    return yoga['yoga_name'] as String? ??
        yoga['name'] as String? ??
        yoga['yoga_detail']?['title'] as String? ??
        'Yoga Pose';
  }

  /// Progress row for a scheduled pose (empty map if none).
  static Map<String, dynamic> progressRecordForPose(
    Map<String, dynamic> scheduledPose,
    List<Map<String, dynamic>> recordYogas,
  ) {
    final yogaId = _asInt(scheduledPose['yoga_id']);
    if (yogaId == null) return {};
    for (final r in recordYogas) {
      if (_asInt(r['yoga_id']) == yogaId) {
        return Map<String, dynamic>.from(r);
      }
    }
    return {};
  }

  /// True only when every required set is done and total hold time reaches 100%.
  static bool isPoseCompleteAtFullDayTarget({
    required Map<String, dynamic> scheduledPose,
    required List<Map<String, dynamic>> recordYogas,
  }) {
    final requiredSets = _asInt(scheduledPose['sets']) ?? 3;
    final secondsPerSet = _asInt(scheduledPose['seconds']) ?? 20;
    final requiredTotal = requiredSets * secondsPerSet;

    final record = progressRecordForPose(scheduledPose, recordYogas);
    if (record.isEmpty) return false;

    final setsList = record['sets'];
    if (setsList is! List || setsList.isEmpty) return false;

    var completeSets = 0;
    var achievedTotal = 0;

    for (var setNum = 1; setNum <= requiredSets; setNum++) {
      Map<String, dynamic> setData = {};
      for (final raw in setsList) {
        if (raw is Map && _asInt(raw['set_number']) == setNum) {
          setData = Map<String, dynamic>.from(raw);
          break;
        }
      }
      final achieved = _asInt(setData['max_achieved_seconds']) ?? 0;
      if (setData['is_set_completed'] == true) completeSets++;
      achievedTotal += achieved.clamp(0, secondsPerSet);
    }

    return completeSets >= requiredSets && achievedTotal >= requiredTotal;
  }

  /// Pose is done for today — skip in camera flow / lock Start (100% target only).
  static bool isPoseFullyDoneForSession({
    required Map<String, dynamic> scheduledPose,
    required List<Map<String, dynamic>> recordYogas,
    Map<int, bool>? completionByYogaId,
  }) {
    // Ignore API `completed` flags from partial sets — require full day target.
    return isPoseCompleteAtFullDayTarget(
      scheduledPose: scheduledPose,
      recordYogas: recordYogas,
    );
  }

  /// Remaining poses for camera / routine start (excludes done poses).
  static YogaSessionPlan buildYogaSessionPlan({
    required List<Map<String, dynamic>> scheduledPoses,
    required List<Map<String, dynamic>> recordYogas,
    Map<String, dynamic>? tappedPose,
    Map<int, bool>? completionByYogaId,
  }) {
    final remaining = <Map<String, dynamic>>[];
    for (final pose in scheduledPoses) {
      if (!isPoseFullyDoneForSession(
        scheduledPose: pose,
        recordYogas: recordYogas,
        completionByYogaId: completionByYogaId,
      )) {
        remaining.add(pose);
      }
    }

    final names = remaining.map(poseDisplayName).toList();
    if (remaining.isEmpty) {
      return const YogaSessionPlan(
        poses: [],
        names: [],
        initialIndex: 0,
      );
    }

    var initialIndex = 0;
    if (tappedPose != null) {
      final tappedId = _asInt(tappedPose['yoga_id']);
      final idx = remaining.indexWhere(
        (p) => _asInt(p['yoga_id']) == tappedId,
      );
      if (idx >= 0) {
        initialIndex = idx;
      }
    }

    return YogaSessionPlan(
      poses: remaining,
      names: names,
      initialIndex: initialIndex,
    );
  }

  static PoseDayProgressSummary summarizePoseDayProgress({
    required Map<String, dynamic> scheduledPose,
    required List<Map<String, dynamic>> recordYogas,
    double? accuracyOverride,
    int? routineId,
  }) {
    final setsRequired = _asInt(scheduledPose['sets']) ?? 3;
    final secondsPerSet = _asInt(scheduledPose['seconds']) ?? 20;
    final requiredSecondsTotal = setsRequired * secondsPerSet;

    final record = progressRecordForPose(scheduledPose, recordYogas);
    final setsList = record['sets'];
    final setDetails = <PoseSetDayDetail>[];
    var achievedSecondsTotal = 0;
    var setsCompleted = 0;

    for (var setNum = 1; setNum <= setsRequired; setNum++) {
      Map<String, dynamic> setData = {};
      if (setsList is List) {
        for (final raw in setsList) {
          if (raw is Map && _asInt(raw['set_number']) == setNum) {
            setData = Map<String, dynamic>.from(raw);
            break;
          }
        }
      }
      final achieved = _asInt(setData['max_achieved_seconds']) ?? 0;
      final isSetDone = setData['is_set_completed'] == true;
      if (isSetDone) setsCompleted++;
      achievedSecondsTotal += achieved.clamp(0, secondsPerSet);

      setDetails.add(
        PoseSetDayDetail(
          setNumber: setNum,
          requiredSeconds: secondsPerSet,
          achievedSeconds: achieved,
          isSetCompleted: isSetDone,
        ),
      );
    }

    final isFullyDone = isPoseCompleteAtFullDayTarget(
      scheduledPose: scheduledPose,
      recordYogas: recordYogas,
    );
    final hasAnyProgress = setDetails.any((s) => s.achievedSeconds > 0);
    final yogaId = _asInt(scheduledPose['yoga_id']);
    final attemptsUsed = routineId != null && yogaId != null
        ? partialContinueAttemptsUsed(routineId, yogaId)
        : 0;
    final partialContinueExhausted = routineId != null &&
        yogaId != null &&
        hasAnyProgress &&
        !isFullyDone &&
        isPartialContinueExhausted(routineId, yogaId);

    double? accuracy = accuracyOverride;
    if (accuracy == null && record['accuracy'] != null) {
      accuracy = (record['accuracy'] as num?)?.toDouble();
    }

    return PoseDayProgressSummary(
      setsRequired: setsRequired,
      secondsPerSet: secondsPerSet,
      requiredSecondsTotal: requiredSecondsTotal,
      achievedSecondsTotal: achievedSecondsTotal,
      setsCompleted: setsCompleted,
      isFullyDone: isFullyDone,
      hasAnyProgress: hasAnyProgress,
      partialContinueExhausted: partialContinueExhausted,
      partialContinueAttemptsUsed: attemptsUsed,
      partialContinueAttemptsMax: maxPartialContinueAttempts(),
      sets: setDetails,
      accuracyPercent: accuracy,
    );
  }
}

class YogaSessionPlan {
  const YogaSessionPlan({
    required this.poses,
    required this.names,
    required this.initialIndex,
  });

  final List<Map<String, dynamic>> poses;
  final List<String> names;
  final int initialIndex;

  bool get isEmpty => poses.isEmpty;

  /// Full routine starting at [tappedPose] (allows redo of completed poses).
  static YogaSessionPlan redoFromPose({
    required List<Map<String, dynamic>> scheduledPoses,
    required Map<String, dynamic> tappedPose,
  }) {
    if (scheduledPoses.isEmpty) {
      return const YogaSessionPlan(poses: [], names: [], initialIndex: 0);
    }
    final names =
        scheduledPoses.map(RoutineTodayProgressHelper.poseDisplayName).toList();
    final tappedId = _parseYogaId(tappedPose['yoga_id']);
    var idx = 0;
    if (tappedId != null) {
      final found = scheduledPoses.indexWhere(
        (p) => _parseYogaId(p['yoga_id']) == tappedId,
      );
      if (found >= 0) idx = found;
    }
    return YogaSessionPlan(
      poses: scheduledPoses,
      names: names,
      initialIndex: idx,
    );
  }
}

class PoseSetDayDetail {
  const PoseSetDayDetail({
    required this.setNumber,
    required this.requiredSeconds,
    required this.achievedSeconds,
    required this.isSetCompleted,
  });

  final int setNumber;
  final int requiredSeconds;
  final int achievedSeconds;
  final bool isSetCompleted;

  double get timePercent => requiredSeconds > 0
      ? (achievedSeconds / requiredSeconds * 100).clamp(0, 100)
      : 0;
}

class PoseDayProgressSummary {
  const PoseDayProgressSummary({
    required this.setsRequired,
    required this.secondsPerSet,
    required this.requiredSecondsTotal,
    required this.achievedSecondsTotal,
    required this.setsCompleted,
    required this.isFullyDone,
    required this.hasAnyProgress,
    this.partialContinueExhausted = false,
    this.partialContinueAttemptsUsed = 0,
    this.partialContinueAttemptsMax = 5,
    required this.sets,
    this.accuracyPercent,
  });

  final int setsRequired;
  final int secondsPerSet;
  final int requiredSecondsTotal;
  final int achievedSecondsTotal;
  final int setsCompleted;
  final bool isFullyDone;
  final bool hasAnyProgress;
  final bool partialContinueExhausted;
  final int partialContinueAttemptsUsed;
  final int partialContinueAttemptsMax;
  final List<PoseSetDayDetail> sets;
  final double? accuracyPercent;

  int get partialContinueAttemptsRemaining =>
      (partialContinueAttemptsMax - partialContinueAttemptsUsed).clamp(0, 999);

  double get timePercent => requiredSecondsTotal > 0
      ? (achievedSecondsTotal / requiredSecondsTotal * 100).clamp(0, 100)
      : 0;

  String get actionLabel {
    if (!hasAnyProgress) return 'Start';
    if (isFullyDone) return 'Redo';
    if (partialContinueExhausted) return 'Incomplete';
    return 'Continue';
  }

  bool get canResumePartial =>
      hasAnyProgress && !isFullyDone && !partialContinueExhausted;
}

int? _parseYogaId(dynamic value) {
  if (value is int) return value;
  return int.tryParse('$value');
}
