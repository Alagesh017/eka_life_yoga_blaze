// ignore_for_file: deprecated_member_use, prefer_const_constructors_in_immutables
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:go_router/go_router.dart';

import '../../app/common/utils/app_bottom_sheet.dart';
import '../../app/common/utils/timezone_utils.dart';
import '../../app/core/config/globals.dart';
import '../../app/navigation/routes/routes.dart';
import '../../styles/themes/app_button_theme.dart';
import '../../styles/themes/app_colors.dart';
import 'helpers/step_counter_theme.dart';
import '../../app/core/shell/home_shell_controller.dart';
import '../../widgets/common_widgets/exit_confirmation_dialog.dart';
import '../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../widgets/custom_appbar.dart';
import 'package:pedometer_2/pedometer_2.dart' as p2;

import 'helpers/step_motion_state.dart';
import 'helpers/step_walk_session.dart';
import 'repository/health_step_counter_repository.dart';
import 'step_counter_diagnostics.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';
import 'step_counter_service.dart';
import 'step_counter_home_bootstrap.dart';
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
  static const _kLastKnownSteps = 'sc_last_known_steps';
  static const _kNotificationDisplaySteps = 'sc_notification_display_steps';
  static const _kNotificationDisplayDate = 'sc_notification_display_date';
  static const _kServerSteps = 'sc_server_steps';
  static const _kServerStepsDate = 'sc_server_steps_date';
  static const _syncInterval = Duration(minutes: 5);
  static const _inactivitySyncInterval = Duration(seconds: 10);

  final _stepRepo = StepCounterRepositoryProvider.instance;

  final todaySteps = 0.obs;
  final goal = 10000.obs;
  final permissionGranted = false.obs;
  final permanentlyDenied = false.obs;
  final initializing = true.obs;
  final errorMessage = RxnString();
  final calibFactor = 1.0.obs;
  final healthPlatformReady = false.obs;
  final trackingSourceLabel = ''.obs;
  final todayDistanceMeters = 0.0.obs;
  final distanceIsEstimated = true.obs;

  bool get isForegroundStepCountingExpected =>
      permissionGranted.value && !initializing.value;

  /// Green dot when the platform step source is actively updating.
  final sensorReceiving = false.obs;
  final sensorDebugLine = ''.obs;
  final motionState = StepMotionState.unknown.obs;
  final _motionTracker = StepMotionTracker();
  DateTime? _lastPedestrianMotionAt;

  StreamSubscription? _stepSub;
  StreamSubscription<p2.PedestrianStatus>? _pedestrianSub;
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

  final walkSessionActive = false.obs;
  final walkSessionLiveSteps = 0.obs;
  final walkSessionTodayTotal = 0.obs;
  final walkSessionCountToday = 0.obs;
  int _walkSessionBaseline = 0;
  DateTime? _walkSessionStartedAt;
  List<WalkSessionRecord> _walkSessionsToday = [];

  /// Live sensor/UI total — server never inflates the ring while tracking.
  int get displaySteps {
    final local = StepEngine.clampForDisplay(
      (todaySteps.value * calibFactor.value).round(),
    );
    final safeLocal =
        StepEngine.isPlausibleDisplaySteps(local) ? local : 0;
    final server = _sanitizeServerSteps(_serverSteps);
    if (permissionGranted.value) {
      if (safeLocal <= 0 && server > 0) return server;
      return safeLocal;
    }
    final merged = safeLocal > server ? safeLocal : server;
    return StepEngine.clampForDisplay(merged);
  }

  void _reconcileServerWithLocal() {
    final local = (todaySteps.value * calibFactor.value).round();
    if (!StepEngine.isPlausibleDailySteps(local)) return;
    if (_serverSteps > local + 300) {
      _serverSteps = local;
      unawaited(
        SharedPreferences.getInstance().then((prefs) async {
          await prefs.setInt(_kServerSteps, local);
          await prefs.setString(_kServerStepsDate, _dateKey(DateTime.now()));
        }),
      );
    }
  }
  double get progress => (displaySteps / goal.value).clamp(0.0, 1.0);
  double get distanceKm {
    final m = todayDistanceMeters.value;
    if (m > 0) return m / 1000.0;
    return displaySteps * 0.000762;
  }

  String get distanceLabel =>
      distanceIsEstimated.value ? 'Distance (est.)' : 'Distance';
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

  Future<void> ensureStarted({
    bool forcePermissionCheck = false,
    bool forceRefresh = false,
  }) async {
    final uid = Globals.sharedPreferences.getString('user_id');
    if (_userId != null && uid != null && uid != _userId) {
      _started = false;
      forceRefresh = true;
    }
    if (_started && forceRefresh && permissionGranted.value) {
      await catchUp();
      return;
    }
    if (_started &&
        !forcePermissionCheck &&
        !forceRefresh &&
        permissionGranted.value) {
      return;
    }
    _started = true;
    initializing.value = true;
    errorMessage.value = null;
    final prefs = await SharedPreferences.getInstance();
    goal.value = (prefs.getInt(_kGoal) ?? 10000).clamp(2000, 15000).toInt();
    calibFactor.value = prefs.getDouble(_kCalibFactor) ?? 1.0;
    _userId = uid;
    healthPlatformReady.value = await _stepRepo.isHealthPlatformInstalled();
    trackingSourceLabel.value = await _stepRepo.trackingSourceLabel();

    final today = _dateKey(DateTime.now());
    _currentDay = today;
    if (await StepEngine.maintainDailyState(prefs)) {
      todaySteps.value = 0;
      _serverSteps = 0;
      _lastSyncedSteps = -1;
      walkSessionActive.value = false;
      walkSessionLiveSteps.value = 0;
    }
    await _loadWalkSessionState(prefs);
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

    if (await StepCounterPermissions.isActivityGranted()) {
      permissionGranted.value = true;
    } else if (forcePermissionCheck) {
      permissionGranted.value =
          await StepCounterPermissions.requestActivityIfNeeded();
    } else {
      permissionGranted.value =
          await StepCounterPermissions.requestActivityIfNeeded();
    }
    if (!permissionGranted.value) {
      sensorReceiving.value = false;
      sensorDebugLine.value = 'Permission missing — tap Retry to allow activity.';
      StepCounterDiagnostics.log(sensorDebugLine.value);
    }
    permanentlyDenied.value = !permissionGranted.value &&
        await StepCounterPermissions.isPermanentlyDenied();

    if (permissionGranted.value) {
      _stepSub?.cancel();
      _inactivityTimer?.cancel();
      _sensorStatusTimer?.cancel();

      try {
        final initial = await _stepRepo
            .refreshTodaySteps()
            .timeout(const Duration(seconds: 12));
        todaySteps.value = StepEngine.clampMonotonicToday(
          initial.steps,
          todaySteps.value,
        );
        todayDistanceMeters.value = initial.distanceMeters ?? 0;
        distanceIsEstimated.value = initial.distanceIsEstimated;
        sensorReceiving.value = true;
        sensorDebugLine.value =
            '${initial.source} today=${initial.steps}';
        motionState.value = _motionTracker.update(
          steps: initial.steps,
          trackingActive: true,
        );
        await _persistLocalSnapshot(prefs);
      } catch (e) {
        StepCounterDiagnostics.logError('initial step read failed', e);
        sensorReceiving.value = false;
        sensorDebugLine.value = 'Read failed: $e';
      }

      _startListening(prefs);
      _startPedestrianMotionListener();
      _sensorStatusTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
        trackingSourceLabel.value = await _stepRepo.trackingSourceLabel();
        healthPlatformReady.value =
            await _stepRepo.isHealthPlatformInstalled();
      });
      _syncTimer?.cancel();
      _syncTimer = Timer.periodic(_syncInterval, (_) => _syncToBackend());
    }
    await refreshStepData();
    _reconcileServerWithLocal();
    initializing.value = false;
    _notifyHomeDashboard(force: true);
  }

  void _startPedestrianMotionListener() {
    _pedestrianSub?.cancel();
  try {
      _pedestrianSub = p2.Pedometer().pedestrianStatusStream().listen(
        (status) {
          _lastPedestrianMotionAt = DateTime.now();
          if (status == p2.PedestrianStatus.walking) {
            motionState.value = StepMotionState.walking;
          } else if (status == p2.PedestrianStatus.stopped) {
            motionState.value = StepMotionState.standing;
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  void _startListening(SharedPreferences prefs) {
    _stepSub = _stepRepo.watchTodaySteps().listen(
      (data) async {
        await _handleDayRollover(prefs);
        var steps = StepEngine.clampMonotonicToday(
          data.steps,
          todaySteps.value,
        );
        if (!StepEngine.isPlausibleDisplaySteps(steps)) {
          final p = await SharedPreferences.getInstance();
          final fixed =
              await StepEngine.reconcileAndroidTodayWithSensor(p);
          if (StepEngine.isPlausibleDisplaySteps(fixed)) {
            steps = StepEngine.clampMonotonicToday(fixed, todaySteps.value);
          } else {
            return;
          }
        }
        final display = StepEngine.clampForDisplay(steps);
        final changed = display != todaySteps.value;
        todaySteps.value = display;
        todayDistanceMeters.value = data.distanceMeters ?? 0;
        distanceIsEstimated.value = data.distanceIsEstimated;
        trackingSourceLabel.value = data.source;
        _reconcileServerWithLocal();
        await _persistLocalSnapshot(prefs);
        sensorReceiving.value = true;
        sensorDebugLine.value = '${data.source} today=$steps';

        final pedestrianFresh = _lastPedestrianMotionAt != null &&
            DateTime.now().difference(_lastPedestrianMotionAt!) <
                const Duration(seconds: 25);
        if (!pedestrianFresh) {
          motionState.value = _motionTracker.update(
            steps: display,
            trackingActive: permissionGranted.value,
          );
        }

        _updateWalkSessionFromDisplay(display);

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
    walkSessionActive.value = false;
    walkSessionLiveSteps.value = 0;
    walkSessionTodayTotal.value = 0;
    walkSessionCountToday.value = 0;
    _walkSessionsToday = [];
    _notifyHomeDashboard(force: true);
  }

  Future<void> _loadWalkSessionState(SharedPreferences prefs) async {
    final state = await StepWalkSessionStore.load(prefs);
    _walkSessionsToday = state.sessions;
    walkSessionTodayTotal.value = state.trackedTotalToday;
    walkSessionCountToday.value = state.sessions.length;
    if (state.active) {
      _walkSessionBaseline = state.baseline;
      walkSessionActive.value = true;
      _walkSessionStartedAt ??= DateTime.now();
      _updateWalkSessionFromDisplay(displaySteps);
    } else {
      walkSessionActive.value = false;
      walkSessionLiveSteps.value = 0;
    }
  }

  void _updateWalkSessionFromDisplay(int display) {
    if (!walkSessionActive.value) return;
    walkSessionLiveSteps.value =
        math.max(0, display - _walkSessionBaseline);
  }

  Future<void> startWalkSession() async {
    if (!permissionGranted.value || walkSessionActive.value) return;
    final prefs = await SharedPreferences.getInstance();
    await StepWalkSessionStore.ensureToday(prefs);
    _walkSessionBaseline = displaySteps;
    _walkSessionStartedAt = DateTime.now();
    await StepWalkSessionStore.startSession(prefs, _walkSessionBaseline);
    walkSessionActive.value = true;
    walkSessionLiveSteps.value = 0;
  }

  Future<void> stopWalkSession() async {
    if (!walkSessionActive.value) return;
    final sessionSteps = walkSessionLiveSteps.value;
    final started = _walkSessionStartedAt ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await StepWalkSessionStore.stopSession(
      prefs,
      sessionSteps: sessionSteps,
      startedAt: started,
      endedAt: DateTime.now(),
    );
    walkSessionActive.value = false;
    walkSessionLiveSteps.value = 0;
    _walkSessionBaseline = 0;
    _walkSessionStartedAt = null;
    await _loadWalkSessionState(prefs);
    unawaited(_syncToBackend(force: true));
  }

  void _applyRemoteWalkSession(Map<String, dynamic>? row) {
    if (row == null) return;
    final tracked = (row['tracked_steps'] as num?)?.toInt();
    final rawSessions = row['walk_sessions'];
    final sessions = <WalkSessionRecord>[];
    if (rawSessions is List) {
      for (final item in rawSessions) {
        if (item is Map) {
          sessions.add(WalkSessionRecord.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    if (tracked == null && sessions.isEmpty) return;
    unawaited(
      SharedPreferences.getInstance().then((prefs) async {
        if (walkSessionActive.value) return;
        await StepWalkSessionStore.applyRemoteDay(
          prefs: prefs,
          trackedSteps: tracked ?? 0,
          sessions: sessions,
        );
        await _loadWalkSessionState(prefs);
      }),
    );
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
      final data = await _stepRepo.refreshTodaySteps();
      if (StepEngine.isPlausibleDailySteps(data.steps)) {
        todaySteps.value = StepEngine.clampMonotonicToday(
          data.steps,
          todaySteps.value,
        );
        todayDistanceMeters.value = data.distanceMeters ?? 0;
        distanceIsEstimated.value = data.distanceIsEstimated;
        _reconcileServerWithLocal();
      }
      await _persistLocalSnapshot(prefs);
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

  int _sanitizeServerSteps(int steps) {
    if (!StepEngine.isPlausibleDisplaySteps(steps)) return 0;
    if (steps > kMaxTrustedServerSteps) return 0;
    return steps;
  }

  /// Writes the current step state locally for display merge + sync.
  Future<void> _persistLocalSnapshot(SharedPreferences prefs) async {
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
        trackedSteps: walkSessionTodayTotal.value,
        walkSessions: StepWalkSessionStore.sessionsToApi(_walkSessionsToday),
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
      _applyRemoteWalkSession(remote);
      final remoteStepsVal = remote?['steps'];
      if (remoteStepsVal is num) {
        final remote = _sanitizeServerSteps(remoteStepsVal.toInt());
        if (remote > _serverSteps) {
          _serverSteps = remote;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt(_kServerSteps, _serverSteps);
          await prefs.setString(_kServerStepsDate, _dateKey(now));
        }
        final rawLocal = todaySteps.value;
        final rawRemote = (remote / calibFactor.value).round();
        if (remote > 0 &&
            rawRemote > rawLocal &&
            rawRemote - rawLocal <= kMaxHealthLeadOverSensorCatchUp) {
          todaySteps.value = StepEngine.clampMonotonicToday(
            rawRemote,
            todaySteps.value,
          );
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt(_kLastKnownSteps, todaySteps.value);
          _notifyHomeDashboard(force: true);
        } else if (rawLocal < 20 && remote > 0 && remote <= kMaxTrustedServerSteps) {
          todaySteps.value = StepEngine.clampMonotonicToday(
            rawRemote,
            todaySteps.value,
          );
        }
      }
      _reconcileServerWithLocal();
    } catch (_) {
      // The local counter remains usable while offline.
    }
    await _syncToBackend(force: true);
  }

  Future<void> syncNow() => _syncToBackend(force: true);

  /// Opens system app / Health Connect settings, then re-checks permissions.
  Future<void> openBackgroundTrackingInSettings() async {
    await StepCounterPermissions.openHealthConnectAppPermissions();
    await Future.delayed(const Duration(milliseconds: 600));
    await ensureStarted(forcePermissionCheck: true);
  }

  Future<void> openHealthConnectSettings() => openBackgroundTrackingInSettings();

  Future<void> openAppSettingsPage(BuildContext context) async {
    if (!context.mounted) return;
    await context.push(Routes.appSettings);
    if (!context.mounted) return;
    await restartStepTracking();
  }

  Future<void> requestHealthPermissions() async {
    permissionGranted.value =
        await StepCounterPermissions.requestActivityIfNeeded();
    permanentlyDenied.value = !permissionGranted.value &&
        await StepCounterPermissions.isPermanentlyDenied();
    if (permissionGranted.value) {
      await restartStepTracking();
    }
  }

  /// Android: prompt to install Health Connect when missing.
  Future<void> showHealthConnectDialogIfNeeded(BuildContext context) async {
    if (!Platform.isAndroid || healthPlatformReady.value) return;
    if (!context.mounted) return;
    if (Get.isRegistered<HomeShellController>()) {
      if (Get.find<HomeShellController>().currentIndex.value != 2) return;
    }
    final pal = _Pal.of(context);
    final install = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Install Health Connect?',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: pal.text,
          ),
        ),
        content: Text(
          'For steps while the app is closed, install Health Connect and allow '
          'step access. Without it, only limited on-device sensor fallback is used.',
          style: GoogleFonts.poppins(fontSize: 14, color: pal.muted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Later', style: GoogleFonts.poppins(color: pal.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Install', style: GoogleFonts.poppins(color: pal.ring)),
          ),
        ],
      ),
    );
    if (install == true) {
      await _stepRepo.openHealthPlatformInstall();
    }
  }

  /// Legacy settings tile hook — re-request health permissions.
  Future<void> onBackgroundServiceToggle(
    bool enable, {
    bool openNativeSettingsOnEnable = false,
  }) async {
    if (enable) {
      await requestHealthPermissions();
      if (openNativeSettingsOnEnable) {
        await StepCounterPermissions.openNativeBackgroundSetup();
      }
    }
  }

  /// Debug-only: wipe local + server step caches.
  Future<void> resetStepCounterForTesting() async {
    if (!kDebugMode) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kServerSteps);
    await prefs.remove(_kServerStepsDate);
    await prefs.remove(_kNotificationDisplaySteps);
    await prefs.remove(_kNotificationDisplayDate);
    await prefs.remove(_kLastKnownSteps);
    await prefs.setBool(StepKeys.baseInitialized, false);
    await prefs.remove(StepKeys.lastRawSteps);
    await prefs.remove(StepKeys.carrySteps);
    _serverSteps = 0;
    _lastSyncedSteps = -1;
    todaySteps.value = 0;
    errorMessage.value = null;
    await StepEngine.writeDisplayCache(prefs, 0);
    await restartStepTracking();
    _notifyHomeDashboard(force: true);
  }

  Future<void> resetAndroidStepBaseline() async {
    if (!Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StepKeys.baseInitialized, false);
    await prefs.remove(StepKeys.lastRawSteps);
    await prefs.remove(StepKeys.carrySteps);
    StepCounterDiagnostics.log('Android step baseline cleared');
    await restartStepTracking();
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

  Future<void> restartStepTracking() async {
    _stepSub?.cancel();
    _started = false;
    await ensureStarted(forcePermissionCheck: true);
  }

  Future<void> onStepsPageVisible(BuildContext context) async {
    if (!permissionGranted.value) return;
    if (Platform.isAndroid && !healthPlatformReady.value) {
      unawaited(showHealthConnectDialogIfNeeded(context));
    }
    await catchUp();
  }

  @override
  void onClose() {
    _homeDashboardWorker?.dispose();
    _homeDashboardWorker = null;
    _syncTimer?.cancel();
    _inactivityTimer?.cancel();
    _sensorStatusTimer?.cancel();
    unawaited(_syncToBackend(force: true));
    _stepSub?.cancel();
    _pedestrianSub?.cancel();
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
      if (!mounted) return;
      await _ctrl.onStepsPageVisible(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (mounted) {
      HomeShellController.dismissTabOverlays(context);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from background / terminated-and-reopened / system Settings.
    if (state == AppLifecycleState.resumed) {
      unawaited(_ctrl.catchUp());
      unawaited(_ctrl.restartStepTracking());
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
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (Get.isRegistered<HomeShellController>()) {
          await Get.find<HomeShellController>().handleShellSystemBack(context);
          return;
        }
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
              onRequestAccess: () => _ctrl.requestHealthPermissions(),
              onOpenHealthConnect: Platform.isAndroid
                  ? _ctrl.openHealthConnectSettings
                  : null,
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
                          left: 0,
                          child: _ActivityMotionBadge(ctrl: _ctrl, pal: pal),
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
                                label: _ctrl.distanceLabel,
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
                  if (_ctrl.permissionGranted.value)
                    Obx(
                      () => _WalkSessionCard(
                        pal: pal,
                        active: _ctrl.walkSessionActive.value,
                        liveSteps: _ctrl.walkSessionLiveSteps.value,
                        todayTracked: _ctrl.walkSessionTodayTotal.value,
                        sessionCount: _ctrl.walkSessionCountToday.value,
                        onStart: _ctrl.startWalkSession,
                        onStop: _ctrl.stopWalkSession,
                      ),
                    ),
                  if (kDebugMode) ...[
                    const SizedBox(height: 12),
                    _ActionTile(
                      title: 'Reset step data (testing)',
                      subtitle: 'Clears local + server step cache for today',
                      icon: Icons.restart_alt_rounded,
                      onTap: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Reset step counter?'),
                            content: const Text(
                              'Testing only: clears cached steps and re-binds the sensor.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Reset'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await _ctrl.resetStepCounterForTesting();
                        }
                      },
                    ),
                  ],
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
// TRACKED WALK SESSION (start / stop — separate from all-day total)
// ===========================================================================
class _WalkSessionCard extends StatelessWidget {
  const _WalkSessionCard({
    required this.pal,
    required this.active,
    required this.liveSteps,
    required this.todayTracked,
    required this.sessionCount,
    required this.onStart,
    required this.onStop,
  });

  final _Pal pal;
  final bool active;
  final int liveSteps;
  final int todayTracked;
  final int sessionCount;
  final VoidCallback onStart;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final sessionSteps = active ? liveSteps : 0;
    final totalTrackedToday = todayTracked + (active ? liveSteps : 0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? pal.ring.withValues(alpha: 0.45) : pal.border,
        ),
        boxShadow: [
          BoxShadow(
            color: pal.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.play_circle_outline_rounded, color: pal.ring, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tracked walk',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pal.text,
                  ),
                ),
              ),
              if (active)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: pal.ring.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Recording',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pal.ring,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Daily total above keeps counting all day. Start when you want steps for this walk only.',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: pal.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$sessionSteps',
                style: GoogleFonts.poppins(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: pal.text,
                  height: 1,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  active ? 'this session' : 'last session',
                  style: GoogleFonts.poppins(fontSize: 13, color: pal.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Today tracked: $totalTrackedToday steps · $sessionCount session${sessionCount == 1 ? '' : 's'}',
            style: GoogleFonts.poppins(fontSize: 12, color: pal.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: active ? null : onStart,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.ring,
                    side: BorderSide(color: pal.ring.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: active ? onStop : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop'),
                  style: FilledButton.styleFrom(
                    backgroundColor: pal.active,
                    disabledBackgroundColor: pal.track,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// WALKING / STANDING (step delta detects motion)
// ===========================================================================
class _ActivityMotionBadge extends StatelessWidget {
  const _ActivityMotionBadge({required this.ctrl, required this.pal});

  final StepCounterPageController ctrl;
  final _Pal pal;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = ctrl.motionState.value;
      final walking = state == StepMotionState.walking;
      return GestureDetector(
        onLongPress: Platform.isAndroid ? ctrl.resetAndroidStepBaseline : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              walking ? Icons.directions_walk_rounded : Icons.emoji_people_rounded,
              size: 40,
              color: (walking || state == StepMotionState.standing)
                  ? pal.ring
                  : pal.muted,
            ),
            const SizedBox(height: 2),
            Text(
              walking
                  ? 'Walking'
                  : state == StepMotionState.standing
                      ? 'Standing'
                      : 'Detecting…',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: pal.muted,
              ),
            ),
          ],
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

class _PermissionDeniedView extends StatelessWidget {
  final Future<void> Function() onRequestAccess;
  final Future<void> Function()? onOpenHealthConnect;
  const _PermissionDeniedView({
    required this.onRequestAccess,
    this.onOpenHealthConnect,
  });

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
                  ? 'Health Permission Required'
                  : 'Step Access Required',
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
                  ? 'Tap below to allow Apple Health to share your step count.'
                  : 'First allow physical activity, then approve Steps for Eka Life Yoga '
                      'in the Health Connect screen. If you already allowed Steps there, '
                      'tap “Open Health Connect” and confirm Eka Life Yoga is on.',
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
              onPressed: () => onRequestAccess(),
              child: Text(
                Platform.isIOS ? 'Allow Health Access' : 'Allow Step Access',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
            if (onOpenHealthConnect != null) ...[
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
                onPressed: () => onOpenHealthConnect!(),
                child: Text(
                  'Open Health Connect Settings',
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
