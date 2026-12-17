import 'dart:async';
import 'dart:io';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/core/services/permission_request_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/step_distance_estimator.dart';
import '../model/daily_step_data.dart';
import '../platform/android_health_permissions_channel.dart';
import '../platform/android_pedometer_live_source.dart';
import '../platform/android_step_sensor_channel.dart';
import '../platform/ios_cmp_step_source.dart';
import '../step_counter_diagnostics.dart';
import '../step_counter_engine.dart';
import 'step_counter_repository.dart';

class StepCounterRepositoryProvider {
  StepCounterRepositoryProvider._();

  static final StepCounterRepository instance = HealthStepCounterRepository();
}

class HealthStepCounterRepository implements StepCounterRepository {
  final Health _health = Health();
  bool _configured = false;
  String _lastSource = 'unknown';

  static const _stepTypes = [HealthDataType.STEPS];
  static const _stepRead = [HealthDataAccess.READ];

  static const _distanceTypes = [HealthDataType.DISTANCE_WALKING_RUNNING];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  static DateTime _startOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  @override
  Future<bool> isAvailable() async {
    if (Platform.isIOS) return true;
    if (!Platform.isAndroid) return false;
    await _ensureConfigured();
    return _health.isHealthConnectAvailable();
  }

  @override
  Future<bool> isHealthPlatformInstalled() => isAvailable();

  Future<bool> _hasAndroidActivityRecognition() async {
    final activity = await Permission.activityRecognition.status;
    return activity.isGranted || activity.isLimited;
  }

  /// Step read access only — distance is optional and must not block the UI.
  Future<bool> _hasHealthStepsReadAccess() async {
    if (Platform.isAndroid) {
      final native = await AndroidHealthPermissionsChannel.hasReadStepsPermission();
      if (native == true) return true;
    }
    try {
      final ok = await _health.hasPermissions(
        _stepTypes,
        permissions: _stepRead,
      );
      if (ok == true) return true;
    } catch (e) {
      StepCounterDiagnostics.log('hasPermissions(steps): $e');
    }
    if (Platform.isIOS) {
      final ok = await _health.hasPermissions(_stepTypes, permissions: _stepRead);
      if (ok == true) return true;
      try {
        final now = DateTime.now();
        await _health.getTotalStepsInInterval(_startOfDay(now), now);
        return true;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  /// True when we can attempt to read steps (may still need HC in-app consent).
  Future<bool> canTrackSteps() async {
    try {
      await _ensureConfigured();
    } catch (e) {
      StepCounterDiagnostics.log('configure: $e');
      return false;
    }
    if (Platform.isAndroid) {
      if (!await _hasAndroidActivityRecognition()) return false;
      if (!await _health.isHealthConnectAvailable()) {
        return AndroidStepSensorChannel.isStepCounterAvailable();
      }
      if (await _hasHealthStepsReadAccess()) return true;
      // HC granted in system UI but plugin still false — still read hybrid.
      return true;
    }
    final motion = await Permission.sensors.status;
    if (!motion.isGranted && !motion.isLimited) return false;
    if (await _hasHealthStepsReadAccess()) return true;
    return IosCmpStepSource.isAvailable();
  }

  @override
  Future<bool> hasPermissions() => canTrackSteps();

  @override
  Future<bool> hasHealthStepsReadAccess() => _hasHealthStepsReadAccess();

  @override
  Future<bool> requestPermissions() async {
    await _ensureConfigured();
    if (Platform.isIOS) {
      final motion = await PermissionRequestGate.run(
        () => Permission.sensors.request(),
      );
      if (!motion.isGranted && !motion.isLimited) return false;
    }
    if (Platform.isAndroid) {
      final activity = await Permission.activityRecognition.status;
      if (!activity.isGranted && !activity.isLimited) {
        final r = await PermissionRequestGate.run(
          () => Permission.activityRecognition.request(),
        );
        if (!r.isGranted && !r.isLimited) return false;
      }
      if (!await _health.isHealthConnectAvailable()) {
        return await AndroidStepSensorChannel.isStepCounterAvailable();
      }
    }
    try {
      final granted = await _health.requestAuthorization(
        _stepTypes,
        permissions: _stepRead,
      );
      if (Platform.isAndroid && granted) {
        unawaited(
          _health.requestAuthorization(
            _distanceTypes,
            permissions: _stepRead,
          ),
        );
        final hist = await _health.isHealthDataHistoryAuthorized();
        if (hist != true) {
          await _health.requestHealthDataHistoryAuthorization();
        }
      }
      if (granted) return true;
      return hasPermissions();
    } catch (e, st) {
      StepCounterDiagnostics.logError('requestPermissions', e, st);
      return hasPermissions();
    }
  }

  @override
  Future<void> openHealthConnectPermissionSettings() async {
    if (!Platform.isAndroid) {
      await openAppSettings();
      return;
    }
    await AndroidHealthPermissionsChannel.openHealthConnectPermissionSettings();
  }

  @override
  Future<void> openHealthPlatformInstall() async {
    if (!Platform.isAndroid) return;
    await _ensureConfigured();
    try {
      await _health.installHealthConnect();
    } catch (e) {
      StepCounterDiagnostics.log('installHealthConnect: $e');
    }
  }

  @override
  Future<String> trackingSourceLabel() async {
    if (_lastSource == 'cmpedometer') return 'Core Motion';
    if (Platform.isIOS) return 'Apple Health';
    if (await isAvailable()) return 'Health Connect';
    if (await AndroidStepSensorChannel.isStepCounterAvailable()) {
      return 'Device step sensor';
    }
    return 'Unavailable';
  }

  @override
  Future<DailyStepData> getTodaySteps() {
    final now = DateTime.now();
    return getStepsForDate(now);
  }

  @override
  Future<DailyStepData> refreshTodaySteps() =>
      getStepsForDate(DateTime.now(), allowCatchUpJump: true);

  Future<int> _readHealthSteps(DateTime dayStart, DateTime dayEnd) async {
    await _ensureConfigured();
    try {
      final total = await _health.getTotalStepsInInterval(dayStart, dayEnd);
      return (total ?? 0).clamp(0, kMaxTrustedHealthDaySteps);
    } catch (e) {
      StepCounterDiagnostics.log('health steps read: $e');
      return 0;
    }
  }

  @override
  Future<DailyStepData> getStepsForDate(
    DateTime date, {
    bool allowCatchUpJump = false,
  }) async {
    final dayStart = _startOfDay(date);
    final dayEnd = date.year == DateTime.now().year &&
            date.month == DateTime.now().month &&
            date.day == DateTime.now().day
        ? DateTime.now()
        : dayStart.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));

    final now = DateTime.now();
    String source;
    int steps;
    double? measuredDistance;
    var distanceEstimated = false;

    if (!await canTrackSteps()) {
      steps = await _cachedSteps(dayStart);
      source = 'cached';
      _lastSource = source;
    } else if (Platform.isIOS) {
      final cmp = await IosCmpStepSource.readTodaySteps();
      var healthSteps = 0;
      if (await _hasHealthStepsReadAccess()) {
        healthSteps = await _readHealthSteps(dayStart, dayEnd);
        measuredDistance = await _sumDistanceMeters(dayStart, dayEnd);
      }
      healthSteps = StepEngine.capHealthForSensorMerge(
        healthSteps: healthSteps,
        sensorSteps: cmp,
        allowCatchUp: allowCatchUpJump,
      );
      steps = StepEngine.mergeSensorWithHealth(
        sensorSteps: cmp,
        healthSteps: healthSteps,
        allowCatchUp: allowCatchUpJump,
      );
      source = cmp >= healthSteps ? 'cmpedometer' : 'apple_health';
      _lastSource = source;
      if (dayStart == _startOfDay(now)) {
        final prefs = await SharedPreferences.getInstance();
        await StepEngine.applyIosTotal(prefs, steps);
      }
    } else {
      var healthSteps = 0;
      var sensorSteps = 0;
      if (await _health.isHealthConnectAvailable()) {
        healthSteps = await _readHealthSteps(dayStart, dayEnd);
        measuredDistance = await _sumDistanceMeters(dayStart, dayEnd);
      }
      if (await AndroidStepSensorChannel.isStepCounterAvailable()) {
        sensorSteps = await AndroidStepSensorChannel.readTodaySteps();
      }
      healthSteps = StepEngine.capHealthForSensorMerge(
        healthSteps: healthSteps,
        sensorSteps: sensorSteps,
        allowCatchUp: allowCatchUpJump,
      );
      steps = StepEngine.mergeSensorWithHealth(
        sensorSteps: sensorSteps,
        healthSteps: healthSteps,
        allowCatchUp: allowCatchUpJump,
      );
      if (dayStart == _startOfDay(now) &&
          steps > sensorSteps &&
          StepEngine.mayAdoptHealthBaseline(
            healthTotal: steps,
            localToday: sensorSteps,
            allowCatchUp: allowCatchUpJump,
          )) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getInt(StepKeys.lastRawSteps);
        if (raw != null) {
          steps = await StepEngine.adoptHealthTotalIfAhead(
            prefs,
            raw,
            steps,
            allowCatchUp: allowCatchUpJump,
          );
        }
      }
      if (sensorSteps >= healthSteps && sensorSteps > 0) {
        source = 'android_sensor';
      } else if (healthSteps > 0) {
        source = 'health_connect';
      } else if (sensorSteps > 0) {
        source = 'android_sensor';
      } else {
        source = 'health_connect';
      }
      _lastSource = source;
      StepCounterDiagnostics.log(
        'hybrid today=$steps health=$healthSteps sensor=$sensorSteps',
      );
    }

    double? distanceMeters = measuredDistance;
    if (distanceMeters == null || distanceMeters <= 0) {
      distanceMeters = StepDistanceEstimator.estimateMeters(steps);
      distanceEstimated = true;
    }

    final data = DailyStepData(
      date: dayStart,
      steps: StepEngine.clampForDisplay(steps),
      distanceMeters: distanceMeters,
      distanceIsEstimated: distanceEstimated,
      source: source,
      updatedAt: now,
    );

    if (dayStart == _startOfDay(now)) {
      await _persistToday(data, allowCatchUpJump: allowCatchUpJump);
    }

    return data;
  }

  Future<double?> _sumDistanceMeters(DateTime start, DateTime end) async {
    try {
      final points = await _health.getHealthDataFromTypes(
        types: [HealthDataType.DISTANCE_WALKING_RUNNING],
        startTime: start,
        endTime: end,
      );
      var sum = 0.0;
      for (final p in points) {
        final v = p.value;
        if (v is NumericHealthValue) {
          sum += v.numericValue.toDouble();
        }
      }
      return sum > 0 ? sum : null;
    } catch (e) {
      StepCounterDiagnostics.log('distance read: $e');
      return null;
    }
  }

  Future<int> _cachedSteps(DateTime dayStart) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (prefs.getString(StepKeys.baseDate) != StepEngine.todayKey(dayStart)) {
      return 0;
    }
    return prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
  }

  Future<void> _persistToday(
    DailyStepData data, {
    bool allowCatchUpJump = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await StepEngine.maintainDailyState(prefs);
    final steps = StepEngine.guardPersistedTodaySteps(
      prefs,
      data.steps,
      allowCatchUpJump: allowCatchUpJump,
    );
    await prefs.setInt(StepKeys.lastKnownSteps, steps);
    await StepEngine.writeDisplayCache(prefs, steps);
  }

  Future<DailyStepData> _todayFromSensorCount(int sensorSteps) async {
    final now = DateTime.now();
    final dayStart = _startOfDay(now);
    double? distanceMeters;
    var distanceEstimated = true;
    if (await _hasHealthStepsReadAccess()) {
      distanceMeters = await _sumDistanceMeters(dayStart, now);
      distanceEstimated = distanceMeters == null || distanceMeters <= 0;
    }
    distanceMeters ??= StepDistanceEstimator.estimateMeters(sensorSteps);
    final data = DailyStepData(
      date: dayStart,
      steps: StepEngine.clampForDisplay(sensorSteps),
      distanceMeters: distanceMeters,
      distanceIsEstimated: distanceEstimated,
      source: 'android_sensor',
      updatedAt: now,
    );
    await _persistToday(data);
    _lastSource = data.source;
    return data;
  }

  @override
  Stream<DailyStepData> watchTodaySteps() {
    return Stream.multi((controller) async {
      Future<void> push(Future<DailyStepData> load) async {
        if (controller.isClosed) return;
        try {
          controller.add(await load);
        } catch (e, st) {
          StepCounterDiagnostics.logError('watchTodaySteps emit', e, st);
        }
      }

      await push(getStepsForDate(DateTime.now(), allowCatchUpJump: false));

      Timer? reconcileTimer;
      StreamSubscription<int>? liveSub;

      if (Platform.isAndroid &&
          await AndroidStepSensorChannel.isStepCounterAvailable()) {
        reconcileTimer = Timer.periodic(
          const Duration(seconds: 30),
          (_) => unawaited(
            push(getStepsForDate(DateTime.now(), allowCatchUpJump: false)),
          ),
        );
        liveSub = AndroidPedometerLiveSource.watchTodaySteps().listen(
          (sensorToday) {
            unawaited(push(_todayFromSensorCount(sensorToday)));
          },
          onError: (e, st) {
            StepCounterDiagnostics.logError('live step stream', e, st);
          },
        );
      } else {
        final interval = Platform.isIOS
            ? const Duration(milliseconds: 900)
            : const Duration(milliseconds: 800);
        reconcileTimer = Timer.periodic(
          interval,
          (_) => unawaited(
            push(getStepsForDate(DateTime.now(), allowCatchUpJump: false)),
          ),
        );
      }

      controller.onCancel = () async {
        reconcileTimer?.cancel();
        await liveSub?.cancel();
      };
    });
  }

  String get lastSource => _lastSource;
}