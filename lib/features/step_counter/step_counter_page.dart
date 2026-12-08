// ignore_for_file: deprecated_member_use, prefer_const_constructors_in_immutables
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pedometer/pedometer.dart'; // PedestrianStatus (Android only)
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/common/utils/app_bottom_sheet.dart';
import '../../app/common/utils/timezone_utils.dart';
import '../../app/core/config/globals.dart';
import '../../styles/themes/app_button_theme.dart';
import '../../styles/themes/app_colors.dart';
import 'helpers/step_counter_theme.dart';
import '../../widgets/common_widgets/exit_confirmation_dialog.dart';
import '../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../widgets/custom_appbar.dart';
import 'android_step_sensor_hub.dart';
import 'step_background_service.dart';
import 'step_counter_diagnostics.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';
import 'step_counter_service.dart';
import 'step_counter_home_bootstrap.dart';
import 'step_tracker.dart';
import '../home_screen/controller/home_controller.dart';

/// ---------------------------------------------------------------------------
/// Theme palette for this page (dark grey in dark mode, light grey in light)
/// ---------------------------------------------------------------------------
class _Pal {
  final bool dark;
  final BuildContext context;

  const _Pal._(this.dark, this.context);

  factory _Pal.of(BuildContext context) => _Pal._(
        Theme.of(context).brightness == Brightness.dark,
        context,
      );

  /// Same as [CustomAppBar] / home shell (`HomeScreenTheme.pageBackground`).
  Color get bg => StepCounterTheme.pageBackground(context);
  Color get card => dark ? const Color(0xFF2A2A2D) : const Color(0xFFFFFFFF);
  Color get text => dark ? const Color(0xFFF2F2F5) : const Color(0xFF3B4559);
  Color get muted => dark ? const Color(0xFFA2A2AB) : const Color(0xFF7D8494);
  Color get track => dark ? const Color(0xFF3C3C40) : const Color(0xFFE4E4E6);
  Color get border => dark ? const Color(0xFF38383C) : const Color(0xFFE2E2E6);
  Color get shadow =>
      dark ? const Color(0x00000000) : const Color(0x1A000000);
  Color get ring => dark ? const Color(0xFF6DB3EC) : const Color(0xFF7FB2DD);
  Color get ringDone => const Color(0xFF4CAF50);
  Color get distance => dark ? const Color(0xFF5BB0F0) : const Color(0xFF4A9BD9);
  Color get calories => const Color(0xFFFF8A3D);
  Color get active => dark ? const Color(0xFFFF6B88) : const Color(0xFFE8506A);
}

class StepCounterPageController extends GetxController {
  static const _kBaseDate = 'sc_base_date';
  static const _kGoal = 'sc_goal';
  static const _kCalibFactor = 'sc_calib_factor';
  static const _kBgEnabled = 'sc_bg_enabled';
  static const _kBgSyncMinutes = 'sc_bg_sync_minutes';
  static const _kBgMinSyncStepDelta = 'sc_bg_min_sync_step_delta';
  static const _kLastKnownSteps = 'sc_last_known_steps';
  static const _kNotificationDisplaySteps = 'sc_notification_display_steps';
  static const _kNotificationDisplayDate = 'sc_notification_display_date';
  static const _kServerSteps = 'sc_server_steps';
  static const _kServerStepsDate = 'sc_server_steps_date';
  static const _syncInterval = Duration(minutes: 5);
  static const _inactivitySyncInterval = Duration(seconds: 10);

  /// Android → hardware sensor, iOS → CoreMotion. Picked automatically.
  final StepTracker _tracker = StepTracker();

  final todaySteps = 0.obs;
  final goal = 10000.obs;
  final status = 'stopped'.obs;
  final permissionGranted = false.obs;
  final permanentlyDenied = false.obs;
  final initializing = true.obs;
  final errorMessage = RxnString();
  final calibFactor = 1.0.obs;
  final bgEnabled = false.obs;
  final bgRunning = false.obs;
  final bgUserDisabled = false.obs;

  /// Android: foreground step service is off while activity permission is OK.
  bool get showBackgroundSetupBanner =>
      Platform.isAndroid &&
      permissionGranted.value &&
      !bgUserDisabled.value &&
      !bgRunning.value;

  bool get backgroundServiceWarningVisible => showBackgroundSetupBanner;
  final bgSyncMinutes = 10.obs;
  final bgMinSyncStepDelta = 25.obs;

  /// Green dot when the platform step source is actively updating.
  final sensorReceiving = false.obs;
  final sensorDebugLine = ''.obs;

  StreamSubscription<int>? _stepSub;
  StreamSubscription<PedestrianStatus>? _statusSub;
  Timer? _syncTimer;
  Timer? _inactivityTimer;
  Timer? _sensorStatusTimer;
  String? _userId;
  String _currentDay = '';
  int _lastSyncedSteps = -1;
  int _serverSteps = 0;
  bool _syncInProgress = false;
  bool _started = false;
  Worker? _homeDashboardWorker;
  DateTime? _lastHomeDashboardNotify;
  int _lastHomeDashboardSteps = -1;

  /// The sensor and backend can report at different times.  Showing the
  /// largest value prevents an older response from making today's total drop.
  int get displaySteps =>
      ((todaySteps.value * calibFactor.value).round() > _serverSteps)
          ? (todaySteps.value * calibFactor.value).round()
          : _serverSteps;
  double get progress => (displaySteps / goal.value).clamp(0.0, 1.0);
  double get distanceKm => displaySteps * 0.000762;
  double get calories => displaySteps * 0.04;
  int get activeMinutes => (displaySteps / 100).round();

  /// Rebuilds home "Today's progress" when steps change (started from home shell).
  void wireHomeDashboardRefresh() {
    _homeDashboardWorker ??= everAll([todaySteps, calibFactor], (_) {
      _notifyHomeDashboard();
    });
    _notifyHomeDashboard(force: true);
  }

  void _notifyHomeDashboard({bool force = false}) {
    if (!Get.isRegistered<HomeController>()) return;
    // Home shell uses Obx; never bump triggers during another route's build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!Get.isRegistered<HomeController>()) return;
      final steps = displaySteps;
      final now = DateTime.now();
      const minInterval = Duration(seconds: 8);
      final intervalOk = _lastHomeDashboardNotify == null ||
          now.difference(_lastHomeDashboardNotify!) >= minInterval;
      final bigJump = _lastHomeDashboardSteps < 0 ||
          (steps - _lastHomeDashboardSteps).abs() >= 20;
      if (!force && !intervalOk && !bigJump) return;
      _lastHomeDashboardNotify = now;
      _lastHomeDashboardSteps = steps;
      HomeController.to.state.progressRefreshTrigger.value++;
    });
  }

  Future<void> ensureStarted({bool forcePermissionCheck = false}) async {
    if (_started && !forcePermissionCheck && permissionGranted.value) return;
    _started = true;
    initializing.value = true;
    errorMessage.value = null;
    final prefs = await SharedPreferences.getInstance();
    goal.value = (prefs.getInt(_kGoal) ?? 10000).clamp(2000, 15000).toInt();
    calibFactor.value = prefs.getDouble(_kCalibFactor) ?? 1.0;
    bgSyncMinutes.value =
        (prefs.getInt(_kBgSyncMinutes) ?? 10).clamp(1, 60).toInt();
    bgMinSyncStepDelta.value =
        (prefs.getInt(_kBgMinSyncStepDelta) ?? 25).clamp(0, 1000).toInt();
    _userId = Globals.sharedPreferences.getString('user_id');

    final today = _dateKey(DateTime.now());
    _currentDay = today;
    if (await StepEngine.maintainDailyState(prefs)) {
      todaySteps.value = 0;
      _serverSteps = 0;
      _lastSyncedSteps = -1;
    }
    if (prefs.getString(_kServerStepsDate) == today) {
      _serverSteps = _sanitizeServerSteps(prefs.getInt(_kServerSteps) ?? 0);
    } else {
      _serverSteps = 0;
      await prefs.remove(_kServerSteps);
      await prefs.setString(_kServerStepsDate, today);
    }

    // Show the cached value immediately while the sensor warms up (today only).
    if (prefs.getString(_kBaseDate) == today) {
      final lastKnown = prefs.getInt(_kLastKnownSteps) ?? 0;
      if (StepEngine.isPlausibleDailySteps(lastKnown) && lastKnown > 0) {
        todaySteps.value = lastKnown;
      } else if (!StepEngine.isPlausibleDailySteps(lastKnown)) {
        await prefs.setInt(_kServerSteps, 0);
        _serverSteps = 0;
        todaySteps.value = 0;
      }
    } else {
      todaySteps.value = 0;
    }

    if (forcePermissionCheck ||
        !await StepCounterPermissions.isActivityGranted()) {
      permissionGranted.value =
          await StepCounterPermissions.requestActivityIfNeeded();
    } else {
      permissionGranted.value = true;
    }
    if (!permissionGranted.value) {
      sensorReceiving.value = false;
      sensorDebugLine.value = 'Permission missing — tap Retry to allow activity.';
      StepCounterDiagnostics.log(sensorDebugLine.value);
    }
    permanentlyDenied.value = !permissionGranted.value &&
        await StepCounterPermissions.isPermanentlyDenied();
    bgEnabled.value = prefs.getBool(_kBgEnabled) ?? false;
    bgUserDisabled.value = prefs.getBool(StepKeys.bgUserDisabled) ?? false;
    bgRunning.value = await StepBackgroundService.isRunning();

    if (permissionGranted.value) {
      _stepSub?.cancel();
      _statusSub?.cancel();
      _inactivityTimer?.cancel();
      _sensorStatusTimer?.cancel();

      await _ensureBackgroundTracking(prefs);

      if (Platform.isAndroid) {
        final hub = AndroidStepSensorHub.instance;
        hub.onStatusChanged = (s) {
          sensorReceiving.value = s.receiving;
          sensorDebugLine.value = s.debugLine;
        };
        await hub.switchToBackgroundPollMode();
        if (prefs.getString(_kBaseDate) == today) {
          final cached = prefs.getInt(_kLastKnownSteps) ?? 0;
          if (cached > 0) todaySteps.value = cached;
        }
      } else {
        try {
          final initial = await _tracker.getTodaySteps().timeout(
            const Duration(seconds: 8),
          );
          todaySteps.value = initial;
          sensorReceiving.value = true;
          sensorDebugLine.value = 'iOS CoreMotion today=$initial';
          await _persistStepsForBackground(prefs);
        } catch (e) {
          StepCounterDiagnostics.logError('iOS initial read failed', e);
          sensorReceiving.value = false;
          sensorDebugLine.value = 'iOS read failed: $e';
        }
      }

      _startListening(prefs);
      _sensorStatusTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (Platform.isAndroid) {
          final s = AndroidStepSensorHub.instance.status;
          sensorReceiving.value = s.receiving;
          sensorDebugLine.value = s.debugLine;
        }
      });
      _syncTimer?.cancel();
      _syncTimer = Timer.periodic(_syncInterval, (_) => _syncToBackend());
    }
    await refreshStepData();
    if (bgEnabled.value && bgRunning.value) {
      final bgPrefs = await SharedPreferences.getInstance();
      await _persistStepsForBackground(bgPrefs);
      StepBackgroundService.notifyPageOpen();
    }
    initializing.value = false;
  }

  void _startListening(SharedPreferences prefs) {
    _stepSub = _tracker.watchTodaySteps().listen(
      (steps) async {
        await _handleDayRollover(prefs);
        final changed = steps != todaySteps.value;
        todaySteps.value = steps;
        await _persistStepsForBackground(prefs);
        if (!Platform.isAndroid) {
          sensorReceiving.value = true;
          sensorDebugLine.value = 'iOS today=$steps';
        }

        // iOS polls every few seconds and re-emits the same number;
        // only a real change should restart the inactivity timer.
        if (changed) {
          _resetInactivityTimer();
          _notifyHomeDashboard();
        }
      },
      onError: (e) {
        StepCounterDiagnostics.logError('watchTodaySteps', e);
        sensorReceiving.value = false;
        sensorDebugLine.value = 'Stream error: $e';
        errorMessage.value = e.toString();
      },
    );

    // Delay pedestrian stream so TYPE_STEP_COUNTER can register first (some OEMs).
    if (Platform.isAndroid) {
      Future.delayed(const Duration(seconds: 3), () {
        if (!permissionGranted.value) return;
        _statusSub?.cancel();
        _statusSub = Pedometer.pedestrianStatusStream.listen(
          (event) {
            status.value = event.status;
            if (event.status.toLowerCase() == 'stopped') {
              _syncToBackend(force: true);
            }
          },
          onError: (e) {
            StepCounterDiagnostics.log('pedestrianStatusStream: $e');
          },
        );
      });
    }
  }

  /// New calendar day → forget yesterday's sync/server numbers.
  Future<void> _handleDayRollover(SharedPreferences prefs) async {
    final today = _dateKey(DateTime.now());
    if (today == _currentDay) return;
    _currentDay = today;
    _lastSyncedSteps = -1;
    await StepEngine.maintainDailyState(prefs);
    _serverSteps = 0;
    todaySteps.value = 0;
    _notifyHomeDashboard(force: true);
  }

  /// Called when the app returns to the foreground: re-reads the counter so
  /// everything walked while the app was in the background is included.
  Future<void> catchUp() async {
    if (!permissionGranted.value) {
      // User may have just enabled the permission from system Settings.
      if (await StepCounterPermissions.isActivityGranted()) {
        await ensureStarted(forcePermissionCheck: true);
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await _handleDayRollover(prefs);
    try {
      todaySteps.value = await _tracker.getTodaySteps();
      await _persistStepsForBackground(prefs);
    } catch (_) {}
    await refreshStepData();
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_inactivitySyncInterval, () {
      _syncToBackend();
    });
  }

  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  int _sanitizeServerSteps(int steps) =>
      StepEngine.isPlausibleDailySteps(steps) ? steps : 0;

  /// Writes the current step state to SharedPreferences for background sync.
  Future<void> _persistStepsForBackground(SharedPreferences prefs) async {
    final todayKey = _dateKey(DateTime.now());
    final existingBaseDate = prefs.getString(_kBaseDate);
    if (existingBaseDate == null || existingBaseDate.isEmpty) {
      await prefs.setString(_kBaseDate, todayKey);
    }
    await prefs.setInt(_kLastKnownSteps, todaySteps.value);
    await prefs.setInt(_kServerSteps, _serverSteps);
    await prefs.setString(_kServerStepsDate, todayKey);
    final steps = displaySteps;
    await prefs.setInt(_kNotificationDisplaySteps, steps);
    await prefs.setString(_kNotificationDisplayDate, todayKey);
  }

  Future<bool> _syncToBackend({bool force = false}) async {
    if (_userId == null || _userId!.isEmpty) return false;
    final steps = displaySteps;
    if (!StepEngine.isPlausibleDailySteps(steps)) return false;
    if (!force && steps == _lastSyncedSteps) return true;
    if (_syncInProgress) return false;
    _syncInProgress = true;
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    try {
      final service = Get.find<StepCounterService>();
      final synced = await service.syncStepData(
        userId: _userId!,
        date: date,
        timezone: TimezoneUtils.deviceTz(),
        steps: steps,
        goal: goal.value,
        distanceKm: distanceKm,
        calories: calories,
        activeMinutes: activeMinutes,
      );
      if (synced) {
        _lastSyncedSteps = steps;
        if (steps > _serverSteps) _serverSteps = steps;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kServerSteps, _serverSteps);
        await prefs.setString(_kServerStepsDate, _dateKey(now));
        await prefs.setInt(_kNotificationDisplaySteps, steps);
        await prefs.setString(_kNotificationDisplayDate, _dateKey(now));
      }
      return synced;
    } catch (_) {
      return false;
    } finally {
      _syncInProgress = false;
    }
  }

  /// Used by pull-to-refresh and when this page is opened.
  Future<void> refreshStepData() async {
    if (_userId == null || _userId!.isEmpty) return;
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    try {
      final service = Get.find<StepCounterService>();
      final remote =
          await service.getStepDataByDate(userId: _userId!, date: date);
      final remoteSteps = remote?['steps'];
      if (remoteSteps is num) {
        final remote = _sanitizeServerSteps(remoteSteps.toInt());
        if (remote > _serverSteps) {
          _serverSteps = remote;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt(_kServerSteps, _serverSteps);
          await prefs.setString(_kServerStepsDate, _dateKey(now));
          await prefs.setInt(_kNotificationDisplaySteps, _serverSteps);
          await prefs.setString(_kNotificationDisplayDate, _dateKey(now));
          todaySteps.refresh();
        }
      }
    } catch (_) {
      // The local counter remains usable while offline.
    }
    await _syncToBackend(force: true);
  }

  Future<void> syncNow() => _syncToBackend(force: true);

  /// Opens system app settings, then re-checks permissions / background service.
  Future<void> openBackgroundTrackingInSettings() async {
    await StepCounterPermissions.openBackgroundTrackingSettings();
    await Future.delayed(const Duration(milliseconds: 500));
    await ensureStarted(forcePermissionCheck: true);
  }

  /// Shown when the Steps tab opens and the foreground step service is off.
  Future<void> showBackgroundEnableDialogIfNeeded(BuildContext context) async {
    if (!showBackgroundSetupBanner) return;
    final pal = _Pal.of(context);
    final enable = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Enable background step tracking?',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: pal.text,
          ),
        ),
        content: Text(
          'Steps keep counting when the app is closed. Allow notifications '
          'and battery settings if Android asks.',
          style: GoogleFonts.poppins(fontSize: 14, color: pal.muted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Not now',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: pal.muted,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Enable',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: pal.ring,
              ),
            ),
          ),
        ],
      ),
    );
    if (enable != true || !context.mounted) return;
    if (Platform.isAndroid &&
        !await StepCounterPermissions.canPostStepForegroundNotification()) {
      await Permission.notification.request();
    }
    await tryEnableBackgroundService();
    if (!context.mounted) return;
    if (!bgRunning.value) {
      await StepCounterPermissions.openBatteryOptimizationSettings();
    }
  }

  Future<void> tryEnableBackgroundService() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StepKeys.bgUserDisabled, false);
    bgUserDisabled.value = false;
    if (Platform.isAndroid &&
        !await StepCounterPermissions.canPostStepForegroundNotification()) {
      await Permission.notification.request();
    }
    if (Platform.isAndroid) {
      await StepCounterPermissions.requestIgnoreBatteryOptimizations(force: true);
    }
    await StepBackgroundService.ensureTrackingAfterPermission(optIn: true);
    bgEnabled.value = true;
    bgRunning.value = await StepBackgroundService.isRunning();
    if (Platform.isAndroid) {
      await AndroidStepSensorHub.instance.switchToBackgroundPollMode();
    }
    await catchUp();
  }

  /// Toggle on the Steps page — re-requests Android permissions then starts service.
  Future<void> onBackgroundServiceToggle(bool enable) async {
    if (!enable) {
      await toggleBackgroundTracking();
      return;
    }
    await tryEnableBackgroundService();
  }

  Future<void> openBackgroundServiceSettings() async {
    await openBackgroundTrackingInSettings();
  }

  /// Clears Android baseline (long-press sensor indicator). First sensor tick
  /// re-anchors; walk a few steps after reset.
  Future<void> resetAndroidStepBaseline() async {
    if (!Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StepKeys.baseInitialized, false);
    await prefs.remove(StepKeys.lastRawSteps);
    await prefs.remove(StepKeys.carrySteps);
    StepCounterDiagnostics.log('Android step baseline cleared');
    await AndroidStepSensorHub.instance.stop();
    _started = false;
    await ensureStarted(forcePermissionCheck: true);
  }

  Future<void> editGoal(BuildContext context) async {
    final tempGoal = goal.value.clamp(2000, 15000).toInt().obs;
    final result = await showAppModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: StepCounterTheme.sheetSurface(ctx),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: BottomSheetSafeBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StepCounterTheme.sheetHandle(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Set Daily Step Goal',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: StepCounterTheme.headingText(ctx),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Choose how many steps you want to take each day',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: StepCounterTheme.mutedText(ctx),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Obx(
                () => Container(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: StepCounterTheme.primaryAccent(ctx)
                        .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${tempGoal.value}',
                        style: GoogleFonts.poppins(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          color: StepCounterTheme.primaryAccent(ctx),
                        ),
                      ),
                      Text(
                        'steps per day',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: StepCounterTheme.mutedText(ctx),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Obx(
                () => SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 8,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 12),
                    activeTrackColor: StepCounterTheme.primaryAccent(ctx),
                    inactiveTrackColor: StepCounterTheme.border(ctx),
                    thumbColor: StepCounterTheme.primaryAccent(ctx),
                  ),
                  child: Slider(
                    value: tempGoal.value.toDouble(),
                    min: 2000,
                    max: 15000,
                    divisions: 130,
                    onChanged: (v) => tempGoal.value = v.round(),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AppButtonTheme.sheetDualActions(
                context: ctx,
                onCancel: () => Navigator.pop(ctx),
                onConfirm: () => Navigator.pop(ctx, tempGoal.value),
                confirmLabel: 'Save',
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) {
      final clamped = result.clamp(2000, 15000).toInt();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kGoal, clamped);
      goal.value = clamped;
      await _syncToBackend(force: true);
    }
  }

  Future<void> calibrate(BuildContext context) async {
    final saved = await showAppModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SensitivitySheet(
        initialFactor: calibFactor.value,
        rawSteps: todaySteps.value,
      ),
    );
    if (saved != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kCalibFactor, saved);
      calibFactor.value = saved;
      await _syncToBackend(force: true);
    }
  }

  Future<void> _ensureBackgroundTracking(SharedPreferences prefs) async {
    if (prefs.getBool(StepKeys.bgUserDisabled) ?? false) return;
    await StepBackgroundService.ensureTrackingAfterPermission(optIn: true);
    bgEnabled.value = true;
    bgRunning.value = await StepBackgroundService.isRunning();
  }

  Future<void> toggleBackgroundTracking() async {
    if (bgEnabled.value && bgRunning.value) {
      await StepBackgroundService.stop();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(StepKeys.bgUserDisabled, true);
      bgUserDisabled.value = true;
      bgEnabled.value = false;
      bgRunning.value = false;
      if (Platform.isAndroid) {
        await AndroidStepSensorHub.instance.ensureListening();
      }
      return;
    }
    if (!await StepCounterPermissions.isActivityGranted()) {
      final ok = await StepCounterPermissions.requestActivityIfNeeded();
      if (!ok) {
        errorMessage.value = Platform.isIOS
            ? 'Motion & Fitness permission is required.'
            : 'Activity recognition permission is required.';
        return;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StepKeys.bgUserDisabled, false);
    bgUserDisabled.value = false;
    if (Platform.isAndroid &&
        !await StepCounterPermissions.canPostStepForegroundNotification()) {
      await Permission.notification.request();
    }
    if (Platform.isAndroid) {
      await StepCounterPermissions.requestIgnoreBatteryOptimizations(force: true);
    }
    await StepBackgroundService.start();
    bgEnabled.value = true;
    bgRunning.value = await StepBackgroundService.isRunning();
    await _persistStepsForBackground(prefs);
    if (Platform.isAndroid) {
      await AndroidStepSensorHub.instance.switchToBackgroundPollMode();
    }
  }

  Future<void> editBackgroundConfig(BuildContext context) async {
    final saved = await showAppModalBottomSheet<_BackgroundStepConfig>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BackgroundConfigSheet(
        initialSyncMinutes: bgSyncMinutes.value,
        initialMinSyncStepDelta: bgMinSyncStepDelta.value,
      ),
    );
    if (saved == null) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBgSyncMinutes, saved.syncMinutes);
    await prefs.setInt(_kBgMinSyncStepDelta, saved.minSyncStepDelta);
    bgSyncMinutes.value = saved.syncMinutes;
    bgMinSyncStepDelta.value = saved.minSyncStepDelta;
    StepBackgroundService.notifySettingsChanged();
  }

  @override
  void onClose() {
    _homeDashboardWorker?.dispose();
    _homeDashboardWorker = null;
    _syncTimer?.cancel();
    _inactivityTimer?.cancel();
    _sensorStatusTimer?.cancel();
    final shouldNotifyBg = bgEnabled.value && bgRunning.value;
    unawaited(_syncToBackend(force: true).then((_) async {
      if (!shouldNotifyBg) return;
      final prefs = await SharedPreferences.getInstance();
      await _persistStepsForBackground(prefs);
      StepBackgroundService.notifyPageClosed();
    }));
    _stepSub?.cancel();
    _statusSub?.cancel();
    super.onClose();
  }
}

// ===========================================================================
// PAGE
// ===========================================================================
class StepCounterPage extends StatefulWidget {
  StepCounterPage({super.key});

  @override
  State<StepCounterPage> createState() => _StepCounterPageState();
}

class _StepCounterPageState extends State<StepCounterPage>
    with WidgetsBindingObserver {
  late final StepCounterPageController _ctrl;

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ctrl = StepCounterHomeBootstrap.controller();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _ctrl.wireHomeDashboardRefresh();
      await _ctrl.ensureStarted();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from background / terminated-and-reopened / system Settings.
    if (state == AppLifecycleState.resumed) {
      _ctrl.catchUp();
    }
  }

  String _formattedDate() {
    final now = DateTime.now();
    return '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldExit = await showExitConfirmationDialog(context);
        if (shouldExit == true) {
          await _ctrl.syncNow();
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: pal.bg,
        appBar: const CustomAppBar(
          imagePath: 'assets/app_logo.png',
          showMenu: true,
          showHomeButton: false,
        ),
        body: Obx(() {
          if (_ctrl.initializing.value) {
            return Center(
              child: CircularProgressIndicator(color: pal.ring),
            );
          }
          if (!_ctrl.permissionGranted.value) {
            return _PermissionDeniedView(
              onRetry: () => _ctrl.ensureStarted(forcePermissionCheck: true),
              onOpenSettings: _ctrl.openBackgroundTrackingInSettings,
            );
          }
          if (_ctrl.errorMessage.value != null) {
            return _ErrorView(
              message: _ctrl.errorMessage.value!,
              onRetry: () => _ctrl.ensureStarted(forcePermissionCheck: true),
            );
          }

          final steps = _ctrl.displaySteps;
          final goal = _ctrl.goal.value;
          final progress = _ctrl.progress;
          final goalReached = steps >= goal;
          final percent = (progress * 100).round();
          final ringColor = goalReached ? pal.ringDone : pal.ring;

          return RefreshIndicator(
            color: pal.ring,
            backgroundColor: pal.card,
            onRefresh: _ctrl.catchUp,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                FeatureShellScrollPadding.list(context).bottom + 16,
              ),
              child: Column(
                children: [
                  // ---------------- Hero card ----------------
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    decoration: BoxDecoration(
                      color: pal.card,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: pal.border),
                      boxShadow: [
                        BoxShadow(
                          color: pal.shadow,
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: 0,
                          right: 0,
                          child: _SensorStatusDot(ctrl: _ctrl),
                        ),
                        Column(
                      children: [
                        Text(
                          _formattedDate(),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: pal.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Today',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: pal.text,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: 250,
                          height: 250,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: progress),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) {
                              return CustomPaint(
                                painter: _RingPainter(
                                  progress: value,
                                  trackColor: pal.track,
                                  progressColor: ringColor,
                                  strokeWidth: 18,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.directions_walk_rounded,
                                        size: 56,
                                        color: pal.muted
                                            .withValues(alpha: 0.55),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '$steps',
                                        style: GoogleFonts.poppins(
                                          fontSize: 44,
                                          height: 1.1,
                                          fontWeight: FontWeight.w700,
                                          color: pal.text,
                                        ),
                                      ),
                                      Text(
                                        'steps',
                                        style: GoogleFonts.poppins(
                                          fontSize: 15,
                                          color: pal.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          goalReached
                              ? '🎉 Goal reached! Great job!'
                              : '$percent% from goal',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: goalReached ? pal.ringDone : pal.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: () => _ctrl.editGoal(context),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 4, horizontal: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Goal: $goal steps',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: pal.muted,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(Icons.edit_rounded,
                                    size: 15, color: pal.muted),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Divider(height: 1, color: pal.border),
                        const SizedBox(height: 18),
                        // ---------------- Stats row ----------------
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.location_on_rounded,
                                color: pal.distance,
                                value:
                                    '${_ctrl.distanceKm.toStringAsFixed(1)} km',
                                label: 'Distance',
                              ),
                            ),
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.local_fire_department_rounded,
                                color: pal.calories,
                                value:
                                    '${_ctrl.calories.toStringAsFixed(0)} kcal',
                                label: 'Calories',
                              ),
                            ),
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.timer_rounded,
                                color: pal.active,
                                value: '${_ctrl.activeMinutes} min',
                                label: 'Active',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_ctrl.backgroundServiceWarningVisible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BackgroundServiceWarningCard(
                        pal: pal,
                        onOpenSettings: _ctrl.openBackgroundServiceSettings,
                        onEnable: _ctrl.tryEnableBackgroundService,
                      ),
                    ),
                  if (Platform.isIOS && _ctrl.permissionGranted.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _IosStepTrackingInfoCard(pal: pal),
                    ),
                  // ---------------- Action tiles ----------------
                  _ActionTile(
                    title: 'Daily Goal',
                    subtitle: 'Current target: $goal steps',
                    icon: Icons.flag_rounded,
                    onTap: () => _ctrl.editGoal(context),
                  ),
                  const SizedBox(height: 12),
                  _ActionTile(
                    title: 'Calibration',
                    subtitle:
                        'Sensitivity: ${(100 * _ctrl.calibFactor.value).toStringAsFixed(0)}%',
                    icon: Icons.tune_rounded,
                    onTap: () => _ctrl.calibrate(context),
                  ),
                  const SizedBox(height: 12),
                  _ActionTile(
                    title: 'Background Fine Tune',
                    subtitle:
                        'Sync ${_ctrl.bgSyncMinutes.value}m • Delta ${_ctrl.bgMinSyncStepDelta.value}',
                    icon: Icons.settings_suggest_rounded,
                    onTap: () => _ctrl.editBackgroundConfig(context),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ===========================================================================
// SENSOR STATUS (Android debug)
// ===========================================================================
class _SensorStatusDot extends StatelessWidget {
  const _SensorStatusDot({required this.ctrl});

  final StepCounterPageController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final receiving = ctrl.sensorReceiving.value;
      final dotColor =
          receiving ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
      return GestureDetector(
        onLongPress: Platform.isAndroid ? ctrl.resetAndroidStepBaseline : null,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: dotColor.withValues(alpha: 0.5),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ===========================================================================
// RING PAINTER
// ===========================================================================
class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..color = progressColor;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor ||
      old.strokeWidth != strokeWidth;
}

// ===========================================================================
// SMALL WIDGETS
// ===========================================================================
class _MiniStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  const _MiniStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: pal.text,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, color: pal.muted),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  const _ActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: pal.border),
            boxShadow: [
              BoxShadow(
                color: pal.shadow,
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: pal.ring.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: pal.ring, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: pal.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: pal.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: pal.muted, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackgroundServiceWarningCard extends StatelessWidget {
  const _BackgroundServiceWarningCard({
    required this.pal,
    required this.onOpenSettings,
    required this.onEnable,
  });

  final _Pal pal;
  final Future<void> Function() onOpenSettings;
  final Future<void> Function() onEnable;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFB74D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFE65100)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Background service is not enabled',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: pal.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Steps may stop updating when the app is closed. Turn on the '
            'background service below or open Settings to allow notifications '
            'and battery access, then try again.',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: pal.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => onOpenSettings(),
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.ring,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Open Settings',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => onEnable(),
            style: OutlinedButton.styleFrom(
              foregroundColor: pal.text,
              side: BorderSide(color: pal.border),
            ),
            child: Text(
              'Try enable again',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _IosStepTrackingInfoCard extends StatelessWidget {
  const _IosStepTrackingInfoCard({required this.pal});

  final _Pal pal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How steps work on iPhone',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: pal.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Steps are read from Motion & Fitness (CoreMotion) while the app is '
            'open and when you return to the app. iOS does not allow continuous '
            'counting after force-quit; your steps are not lost and catch up on next open.',
            style: GoogleFonts.poppins(fontSize: 12, color: pal.muted, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _PermissionDeniedView extends StatelessWidget {
  final VoidCallback onRetry;
  final Future<void> Function()? onOpenSettings;
  const _PermissionDeniedView({required this.onRetry, this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.directions_walk_rounded,
              size: 72,
              color: pal.ring.withValues(alpha: 0.85),
            ),
            const SizedBox(height: 16),
            Text(
              Platform.isIOS
                  ? 'Motion & Fitness Permission Required'
                  : 'Activity Permission Required',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: pal.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              Platform.isIOS
                  ? 'Please allow Motion & Fitness access so the step counter can read your steps'
                  : 'Please grant activity recognition permission to use the step counter',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 14, color: pal.muted),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.ring,
                foregroundColor: AppColors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onRetry,
              child: Text(
                'Try again',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
            if (onOpenSettings != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: pal.text,
                  side: BorderSide(color: pal.border),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => onOpenSettings!(),
                child: Text(
                  Platform.isIOS
                      ? 'Enable Motion & Fitness in Settings'
                      : 'Enable background tracking in Settings',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 72,
              color: AppColors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: pal.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 14, color: pal.muted),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.ring,
                foregroundColor: AppColors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onRetry,
              child: Text(
                'Retry',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// BOTTOM SHEETS
// ===========================================================================
class _BackgroundStepConfig {
  final int syncMinutes;
  final int minSyncStepDelta;

  const _BackgroundStepConfig({
    required this.syncMinutes,
    required this.minSyncStepDelta,
  });
}

class _BackgroundConfigSheet extends StatelessWidget {
  final int initialSyncMinutes;
  final int initialMinSyncStepDelta;

  const _BackgroundConfigSheet({
    required this.initialSyncMinutes,
    required this.initialMinSyncStepDelta,
  });

  @override
  Widget build(BuildContext context) {
    final syncMinutes = initialSyncMinutes.clamp(1, 60).toInt().obs;
    final minSyncStepDelta = initialMinSyncStepDelta.clamp(0, 1000).toInt().obs;

    return Obx(
      () => Container(
        decoration: BoxDecoration(
          color: StepCounterTheme.sheetSurface(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  'Background Fine Tune',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    color: StepCounterTheme.headingText(context),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _ConfigSlider(
                title: 'Backend sync interval',
                valueLabel: '${syncMinutes.value} min',
                value: syncMinutes.value.toDouble(),
                min: 1,
                max: 60,
                divisions: 59,
                onChanged: (v) => syncMinutes.value = v.round(),
              ),
              _ConfigSlider(
                title: 'Minimum sync change',
                valueLabel: '${minSyncStepDelta.value} steps',
                value: minSyncStepDelta.value.toDouble(),
                min: 0,
                max: 1000,
                divisions: 20,
                onChanged: (v) => minSyncStepDelta.value = v.round(),
              ),
              const SizedBox(height: 12),
              AppButtonTheme.sheetDualActions(
                context: context,
                onCancel: () => Navigator.pop(context),
                onConfirm: () => Navigator.pop(
                  context,
                  _BackgroundStepConfig(
                    syncMinutes: syncMinutes.value,
                    minSyncStepDelta: minSyncStepDelta.value,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfigSlider extends StatelessWidget {
  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _ConfigSlider({
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: StepCounterTheme.headingText(context),
                ),
              ),
            ),
            Text(
              valueLabel,
              style: GoogleFonts.poppins(
                color: StepCounterTheme.mutedText(context),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: StepCounterTheme.primaryAccent(context),
            inactiveTrackColor: StepCounterTheme.border(context),
            thumbColor: StepCounterTheme.primaryAccent(context),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SensitivitySheet extends StatelessWidget {
  final double initialFactor;
  final int rawSteps;
  const _SensitivitySheet(
      {required this.initialFactor, required this.rawSteps});

  @override
  Widget build(BuildContext context) {
    final factor = initialFactor.clamp(0.70, 1.0).obs;
    return Obx(
      () => Container(
        decoration: BoxDecoration(
          color: StepCounterTheme.sheetSurface(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Step Sensitivity',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: StepCounterTheme.headingText(context),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                rawSteps > 0
                    ? '${(rawSteps * factor.value).round()} steps (from $rawSteps raw)'
                    : 'Walk a little to preview',
                style: GoogleFonts.poppins(
                  color: StepCounterTheme.mutedText(context),
                ),
              ),
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: StepCounterTheme.primaryAccent(context),
                  inactiveTrackColor: StepCounterTheme.border(context),
                  thumbColor: StepCounterTheme.primaryAccent(context),
                ),
                child: Slider(
                  value: factor.value,
                  min: 0.70,
                  max: 1.0,
                  divisions: 6,
                  onChanged: (v) => factor.value = v,
                ),
              ),
              AppButtonTheme.sheetDualActions(
                context: context,
                onCancel: () => Navigator.pop(context),
                onConfirm: () => Navigator.pop(context, factor.value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
