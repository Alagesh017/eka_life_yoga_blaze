import 'package:shared_preferences/shared_preferences.dart';

import 'step_counter_diagnostics.dart';

/// SharedPreferences keys (same names as before so step_counter_page.dart keeps working).
class StepKeys {
  static const baseSteps = 'sc_base_steps';
  static const baseDate = 'sc_base_date';
  static const goal = 'sc_goal';
  static const bgEnabled = 'sc_bg_enabled';
  /// User turned off background tracking in settings (do not auto-start).
  static const bgUserDisabled = 'sc_bg_user_disabled';
  static const bgSyncMinutes = 'sc_bg_sync_minutes';
  static const bgMinSyncStepDelta = 'sc_bg_min_sync_step_delta';
  static const lastKnownSteps = 'sc_last_known_steps';
  static const displaySteps = 'sc_notification_display_steps';
  static const displayDate = 'sc_notification_display_date';
  static const baseInitialized = 'sc_base_initialized';
  static const serverSteps = 'sc_server_steps';
  static const serverStepsDate = 'sc_server_steps_date';
  static const calibFactor = 'sc_calib_factor';
  static const apiBaseUrl = 'sc_api_base_url';
  static const lastSyncedSteps = 'sc_bg_last_synced_steps';

  // NEW keys
  /// Last raw sensor value seen (Android). Used to detect reboot + day rollover.
  static const lastRawSteps = 'sc_last_raw_steps';
  /// Steps already counted today before the last reboot (Android).
  static const carrySteps = 'sc_carry_steps';
  /// User was shown the battery-optimization system prompt (do not spam).
  static const batteryOptPrompted = 'sc_battery_opt_prompted';
  /// User explicitly opted in to background tracking (Steps toggle / enable dialog).
  static const bgRuntimeConsented = 'sc_bg_runtime_consented';
}

/// Raw sensor / storage sanity (technical upper bound).
const int kMaxPlausibleDailySteps = 120000;

/// What we show in UI / sync — realistic daily max (blocks 50k lifetime-counter bugs).
const int kMaxDisplayDailySteps = 32000;

/// Max server value we'll trust when merging with local.
const int kMaxTrustedServerSteps = 28000;

/// Max server increase over local when adopting remote.
const int kMaxRemoteAdoptDelta = 600;

/// Max raw counter delta per sensor event (blocks OEM glitches / double ticks).
const int kMaxRawDeltaPerReading = 450;

/// Max increase in "today" between consecutive readings in the UI isolate.
const int kMaxStepJumpPerUpdate = 600;

/// Health Connect may return lifetime / corrupt totals — never trust above this in live UI.
const int kMaxTrustedHealthDaySteps = 26000;

/// Stored totals at/near display cap are almost always a baseline bug, not a real walk.
const int kSuspectPinnedDisplaySteps = 28000;

/// Foreground merge: health may only lead the live sensor by this much.
const int kMaxHealthLeadOverSensorLive = kMaxRemoteAdoptDelta;

/// App resume: bounded health catch-up above live sensor (no huge spikes).
const int kMaxHealthLeadOverSensorCatchUp = 4000;

class StepEngine {
  static String todayKey([DateTime? d]) {
    final n = d ?? DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  static bool isPlausibleDailySteps(int steps) =>
      steps >= 0 && steps <= kMaxPlausibleDailySteps;

  static bool isPlausibleDisplaySteps(int steps) =>
      steps >= 0 && steps <= kMaxDisplayDailySteps;

  static int clampForDisplay(int steps) {
    if (steps < 0) return 0;
    if (steps > kMaxDisplayDailySteps) return kMaxDisplayDailySteps;
    return steps;
  }

  /// Clears stored totals when the calendar day changes (foreground or background).
  ///
  /// On Android, anchors [StepKeys.baseSteps] to the last raw sensor reading so
  /// "today" starts at 0 even before the next step event.
  static Future<bool> applyDayRollover(SharedPreferences prefs) async {
    await prefs.reload();
    final today = todayKey();
    final baseDate = prefs.getString(StepKeys.baseDate);
    final serverDate = prefs.getString(StepKeys.serverStepsDate);
    final displayDate = prefs.getString(StepKeys.displayDate);

    final stale = baseDate != today ||
        serverDate != today ||
        displayDate != today;
    if (!stale) return false;

    final lastRaw = prefs.getInt(StepKeys.lastRawSteps);
    final initialized = prefs.getBool(StepKeys.baseInitialized) ?? false;

    await prefs.setString(StepKeys.baseDate, today);
    await prefs.setInt(StepKeys.carrySteps, 0);
    await prefs.setInt(StepKeys.lastKnownSteps, 0);
    await prefs.setInt(StepKeys.serverSteps, 0);
    await prefs.setString(StepKeys.serverStepsDate, today);
    await prefs.setInt(StepKeys.displaySteps, 0);
    await prefs.setString(StepKeys.displayDate, today);
    await prefs.setInt(StepKeys.lastSyncedSteps, 0);

    if (initialized && lastRaw != null) {
      await prefs.setInt(StepKeys.baseSteps, lastRaw);
    }

    StepCounterDiagnostics.log('day rollover -> $today (bg/fg)');
    return true;
  }

  /// Reload prefs, roll the calendar day if needed, refresh display cache.
  static Future<bool> maintainDailyState(SharedPreferences prefs) async {
    await prefs.reload();
    final rolled = await applyDayRollover(prefs);
    if (rolled) {
      await writeDisplayCache(prefs, 0);
    }
    return rolled;
  }

  /// Fixes prefs only when clearly inflated — never wipes a valid lower baseline.
  static Future<int> reconcileAndroidTodayWithSensor(
    SharedPreferences prefs,
  ) async {
    final today = todayKey();
    if (prefs.getString(StepKeys.baseDate) != today) return 0;
    if (!(prefs.getBool(StepKeys.baseInitialized) ?? false)) return 0;

    final lastRaw = prefs.getInt(StepKeys.lastRawSteps);
    final base = prefs.getInt(StepKeys.baseSteps);
    if (lastRaw == null || base == null) {
      return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    }

    final carry = prefs.getInt(StepKeys.carrySteps) ?? 0;
    final computed = (carry + lastRaw - base).clamp(0, kMaxDisplayDailySteps);
    var stored = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;

    final inflated = stored >= kSuspectPinnedDisplaySteps ||
        !isPlausibleDisplaySteps(stored);

    if (inflated) {
      StepCounterDiagnostics.log(
        'reconcile inflate fix: stored=$stored computed=$computed',
      );
      stored = computed;
      await prefs.setInt(StepKeys.lastKnownSteps, stored);
      await writeDisplayCache(prefs, clampForDisplay(stored));
    } else if (computed > stored) {
      if (computed - stored <= kMaxStepJumpPerUpdate) {
        stored = computed;
        await prefs.setInt(StepKeys.lastKnownSteps, stored);
        await writeDisplayCache(prefs, clampForDisplay(stored));
      }
    }
    return stored;
  }

  /// Re-anchor Android sensor when stored "today" is clearly lifetime counter noise.
  static Future<int> repairAndroidBaseline(
    SharedPreferences prefs,
    int raw,
  ) async {
    final today = todayKey();
    final keep = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    await prefs.setString(StepKeys.baseDate, today);
    await prefs.setInt(StepKeys.carrySteps, 0);
    await prefs.setInt(StepKeys.lastRawSteps, raw);
    await prefs.setBool(StepKeys.baseInitialized, true);
    if (isPlausibleDisplaySteps(keep) && keep > 0 && keep < kSuspectPinnedDisplaySteps) {
      await prefs.setInt(StepKeys.baseSteps, raw - keep);
      await prefs.setInt(StepKeys.lastKnownSteps, keep);
      await writeDisplayCache(prefs, clampForDisplay(keep));
      return keep;
    }
    await prefs.setInt(StepKeys.baseSteps, raw);
    await prefs.setInt(StepKeys.lastKnownSteps, 0);
    await writeDisplayCache(prefs, 0);
    return 0;
  }

  /// ANDROID: convert a raw TYPE_STEP_COUNTER value (steps since boot)
  /// into "steps today". Handles first run, new day and phone reboot.
  static Future<int> applyAndroidReading(
    SharedPreferences prefs,
    int raw,
  ) async {
    await prefs.reload(); // other isolate may have written
    final today = todayKey();
    final savedDate = prefs.getString(StepKeys.baseDate);
    final initialized = prefs.getBool(StepKeys.baseInitialized) ?? false;
    final lastRaw = prefs.getInt(StepKeys.lastRawSteps);

    if (!initialized) {
      // First ever reading: ignore all pre-install steps.
      await prefs.setString(StepKeys.baseDate, today);
      await prefs.setInt(StepKeys.baseSteps, raw);
      await prefs.setInt(StepKeys.carrySteps, 0);
      await prefs.setInt(StepKeys.lastKnownSteps, 0);
      await prefs.setInt(StepKeys.lastRawSteps, raw);
      await prefs.setBool(StepKeys.baseInitialized, true);
      return 0;
    }

    if (savedDate != today) {
      // New day. Prefer yesterday's last raw so steps since midnight count.
      // If missing, anchor on this reading so we never treat lifetime raw as "today".
      final anchor = (lastRaw != null && raw >= lastRaw) ? lastRaw : raw;
      await prefs.setString(StepKeys.baseDate, today);
      await prefs.setInt(StepKeys.baseSteps, anchor);
      await prefs.setInt(StepKeys.carrySteps, 0);
    } else if (lastRaw != null && raw < lastRaw) {
      // Sensor counter reset (reboot). Anchor at current raw — never base=0 + lifetime raw.
      final soFar = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
      await prefs.setInt(StepKeys.carrySteps, soFar);
      await prefs.setInt(StepKeys.baseSteps, raw);
      await prefs.setInt(StepKeys.lastRawSteps, raw);
      await prefs.setInt(StepKeys.lastKnownSteps, soFar);
      await writeDisplayCache(prefs, clampForDisplay(readDisplaySteps(prefs)));
      return soFar;
    } else if (lastRaw != null &&
        savedDate == today &&
        raw - lastRaw > kMaxRawDeltaPerReading) {
      // Single huge jump (sensor bug or duplicate stream) — hold today's total.
      final soFar = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
      StepCounterDiagnostics.log(
        'raw jump ${raw - lastRaw} (raw=$raw last=$lastRaw) — clamping today=$soFar',
      );
      await prefs.setInt(StepKeys.baseSteps, raw - soFar);
      await prefs.setInt(StepKeys.lastRawSteps, raw);
      await prefs.setInt(StepKeys.lastKnownSteps, soFar);
      return soFar;
    }

    var base = prefs.getInt(StepKeys.baseSteps);
    if (base == null) {
      base = raw;
      await prefs.setInt(StepKeys.baseSteps, raw);
    }
    final carry = prefs.getInt(StepKeys.carrySteps) ?? 0;
    var todaySteps = carry + raw - base;
    if (todaySteps < 0) todaySteps = 0;

    final previous = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    if (previous > 0 &&
        todaySteps > previous + kMaxStepJumpPerUpdate &&
        raw - base > kMaxStepJumpPerUpdate + carry) {
      StepCounterDiagnostics.log(
        'spike guard: today=$todaySteps prev=$previous raw=$raw base=$base — re-anchor',
      );
      await prefs.setInt(StepKeys.baseSteps, raw - (previous - carry));
      todaySteps = previous;
    }

    if (todaySteps >= kSuspectPinnedDisplaySteps) {
      StepCounterDiagnostics.log(
        'pinned/max today=$todaySteps raw=$raw base=$base — repair',
      );
      if (previous > 0 && previous < kSuspectPinnedDisplaySteps) {
        await prefs.setInt(StepKeys.baseSteps, raw - (previous - carry));
        todaySteps = previous;
      } else {
        return repairAndroidBaseline(prefs, raw);
      }
    }

    todaySteps = todaySteps.clamp(0, kMaxDisplayDailySteps);

    if (!isPlausibleDisplaySteps(todaySteps)) {
      StepCounterDiagnostics.log(
        'implausible today=$todaySteps raw=$raw base=$base — re-anchoring',
      );
      return repairAndroidBaseline(prefs, raw);
    }

    await prefs.setInt(StepKeys.lastRawSteps, raw);
    await prefs.setInt(StepKeys.lastKnownSteps, todaySteps);
  await writeDisplayCache(prefs, clampForDisplay(readDisplaySteps(prefs)));
    return todaySteps;
  }

  /// When Health Connect / HealthKit has more steps (app was killed), nudge
  /// the Android sensor baseline so local math catches up without a low cap.
  /// Sensor is source of truth; health may only nudge ahead within a tight band.
  static int mergeSensorWithHealth({
    required int sensorSteps,
    required int healthSteps,
    required bool allowCatchUp,
  }) {
    final sensor = clampForDisplay(sensorSteps);
    final health = capHealthForSensorMerge(
      healthSteps: healthSteps,
      sensorSteps: sensor,
      allowCatchUp: allowCatchUp,
    );
    if (sensor <= 0) return health;
    if (health <= sensor) return sensor;
    final gap = health - sensor;
    final maxLead = allowCatchUp
        ? kMaxHealthLeadOverSensorCatchUp
        : kMaxHealthLeadOverSensorLive;
    return gap <= maxLead ? health : sensor;
  }

  static int capHealthForSensorMerge({
    required int healthSteps,
    required int sensorSteps,
    required bool allowCatchUp,
  }) {
    if (healthSteps <= 0) return 0;
    var capped = healthSteps.clamp(0, kMaxTrustedHealthDaySteps);
    final maxLead = allowCatchUp
        ? kMaxHealthLeadOverSensorCatchUp
        : kMaxHealthLeadOverSensorLive;
    if (sensorSteps > 0 && capped > sensorSteps + maxLead) {
      capped = sensorSteps + maxLead;
    }
    if (sensorSteps <= 0 && !allowCatchUp && capped > maxLead) {
      capped = maxLead;
    }
    return clampForDisplay(capped);
  }

  static bool mayAdoptHealthBaseline({
    required int healthTotal,
    required int localToday,
    required bool allowCatchUp,
  }) {
    if (healthTotal <= localToday) return false;
    if (healthTotal >= kSuspectPinnedDisplaySteps) return false;
    final gap = healthTotal - localToday;
    final maxGap = allowCatchUp
        ? kMaxHealthLeadOverSensorCatchUp
        : kMaxHealthLeadOverSensorLive;
    return gap <= maxGap;
  }

  static Future<int> adoptHealthTotalIfAhead(
    SharedPreferences prefs,
    int raw,
    int healthTotal, {
    bool allowCatchUp = false,
  }) async {
    if (healthTotal <= 0) {
      return applyAndroidReading(prefs, raw);
    }
    var today = await applyAndroidReading(prefs, raw);
    if (!mayAdoptHealthBaseline(
      healthTotal: healthTotal,
      localToday: today,
      allowCatchUp: allowCatchUp,
    )) {
      return today;
    }

    final carry = prefs.getInt(StepKeys.carrySteps) ?? 0;
    final target = healthTotal.clamp(0, kMaxDisplayDailySteps);
    final newBase = raw - (target - carry);
    await prefs.setInt(StepKeys.baseSteps, newBase);
    await prefs.setInt(StepKeys.lastKnownSteps, target);
    await prefs.setInt(StepKeys.lastRawSteps, raw);
    await writeDisplayCache(prefs, clampForDisplay(target));
    StepCounterDiagnostics.log(
      'adopt health ahead: local=$today health=$healthTotal raw=$raw',
    );
    return target;
  }

  /// Blocks persisting Health Connect spikes or pinned 32k totals into prefs.
  static int guardPersistedTodaySteps(
    SharedPreferences prefs,
    int candidate, {
    bool allowCatchUpJump = false,
  }) {
    final prev = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    var next = clampForDisplay(candidate);

    if (prev > 0 && next < prev) {
      return prev;
    }

    if (next >= kSuspectPinnedDisplaySteps && prev < kSuspectPinnedDisplaySteps) {
      StepCounterDiagnostics.log(
        'persist reject: suspect max $next (prev $prev)',
      );
      return prev;
    }
    if (!allowCatchUpJump &&
        prev > 0 &&
        next > prev + kMaxStepJumpPerUpdate) {
      StepCounterDiagnostics.log(
        'persist reject: spike $next (prev $prev)',
      );
      return prev;
    }
    if (allowCatchUpJump &&
        prev > 0 &&
        next > prev + kMaxHealthLeadOverSensorCatchUp) {
      next = prev + kMaxHealthLeadOverSensorCatchUp;
    }
    return next;
  }

  /// UI + storage: today's count must not drop unless the calendar day changes.
  static int clampMonotonicToday(int next, int previous) {
    next = clampForDisplay(next);
    if (previous <= 0) return next;
    if (next < previous) return previous;
    if (next - previous > kMaxStepJumpPerUpdate) return previous;
    return next;
  }

  static int clampDisplayedDelta(int next, int previous) =>
      clampMonotonicToday(next, previous);

  /// iOS: CoreMotion already gives us "steps since midnight", just store it.
  static Future<void> applyIosTotal(SharedPreferences prefs, int total) async {
    await prefs.setString(StepKeys.baseDate, todayKey());
    await prefs.setBool(StepKeys.baseInitialized, true);
    await prefs.setInt(StepKeys.lastKnownSteps, total);
    await writeDisplayCache(prefs, readDisplaySteps(prefs));
  }

  static int readDisplaySteps(SharedPreferences prefs) {
    final today = todayKey();

    final calib = prefs.getDouble(StepKeys.calibFactor) ?? 1.0;
    final serverDate = prefs.getString(StepKeys.serverStepsDate);
    var serverDisplay =
        serverDate == today ? (prefs.getInt(StepKeys.serverSteps) ?? 0) : 0;
    if (!isPlausibleDisplaySteps(serverDisplay) ||
        serverDisplay > kMaxTrustedServerSteps) {
      serverDisplay = 0;
    }

    if (prefs.getString(StepKeys.baseDate) != today) return serverDisplay;

    var rawToday = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    if (!isPlausibleDisplaySteps(rawToday)) rawToday = 0;
    final localDisplay = clampForDisplay((rawToday * calib).round());
    if (rawToday > 0 && serverDisplay > localDisplay + kMaxRemoteAdoptDelta) {
      return localDisplay;
    }
    final merged =
        localDisplay > serverDisplay ? localDisplay : serverDisplay;
    return clampForDisplay(merged);
  }

  static Future<void> writeDisplayCache(
    SharedPreferences prefs,
    int steps,
  ) async {
    await prefs.setInt(StepKeys.displaySteps, steps);
    await prefs.setString(StepKeys.displayDate, todayKey());
  }
}
