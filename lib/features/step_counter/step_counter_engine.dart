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
}

/// Upper bound for one day (guards TYPE_STEP_COUNTER / server glitches).
const int kMaxPlausibleDailySteps = 120000;

class StepEngine {
  static String todayKey([DateTime? d]) {
    final n = d ?? DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  static bool isPlausibleDailySteps(int steps) =>
      steps >= 0 && steps <= kMaxPlausibleDailySteps;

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

  /// Re-anchor Android sensor when stored "today" is clearly lifetime counter noise.
  static Future<int> repairAndroidBaseline(
    SharedPreferences prefs,
    int raw,
  ) async {
    final today = todayKey();
    await prefs.setString(StepKeys.baseDate, today);
    await prefs.setInt(StepKeys.baseSteps, raw);
    await prefs.setInt(StepKeys.carrySteps, 0);
    await prefs.setInt(StepKeys.lastRawSteps, raw);
    await prefs.setInt(StepKeys.lastKnownSteps, 0);
    await prefs.setBool(StepKeys.baseInitialized, true);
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
      // Sensor counter reset => phone rebooted. Keep what we had today.
      final soFar = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
      await prefs.setInt(StepKeys.carrySteps, soFar);
      await prefs.setInt(StepKeys.baseSteps, 0);
    }

    var base = prefs.getInt(StepKeys.baseSteps);
    if (base == null) {
      base = raw;
      await prefs.setInt(StepKeys.baseSteps, raw);
    }
    final carry = prefs.getInt(StepKeys.carrySteps) ?? 0;
    var todaySteps = (carry + raw - base).clamp(0, 1 << 30);

    if (!isPlausibleDailySteps(todaySteps)) {
      StepCounterDiagnostics.log(
        'implausible today=$todaySteps raw=$raw base=$base — re-anchoring',
      );
      return repairAndroidBaseline(prefs, raw);
    }

    await prefs.setInt(StepKeys.lastRawSteps, raw);
    await prefs.setInt(StepKeys.lastKnownSteps, todaySteps);
    return todaySteps;
  }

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
    if (!isPlausibleDailySteps(serverDisplay)) serverDisplay = 0;

    if (prefs.getString(StepKeys.baseDate) != today) return serverDisplay;

    var rawToday = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    if (!isPlausibleDailySteps(rawToday)) rawToday = 0;
    final localDisplay = (rawToday * calib).round();
    return localDisplay > serverDisplay ? localDisplay : serverDisplay;
  }

  static Future<void> writeDisplayCache(
    SharedPreferences prefs,
    int steps,
  ) async {
    await prefs.setInt(StepKeys.displaySteps, steps);
    await prefs.setString(StepKeys.displayDate, todayKey());
  }
}
