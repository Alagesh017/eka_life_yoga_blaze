import 'dart:async';

import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'step_background_service.dart';
import 'step_counter_diagnostics.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';

/// Android step source for the UI isolate.
/// When the foreground [StepBackgroundService] is running, we **poll**
/// SharedPreferences instead of opening a second TYPE_STEP_COUNTER listener.
class AndroidStepSensorHub {
  AndroidStepSensorHub._();
  static final AndroidStepSensorHub instance = AndroidStepSensorHub._();

  final StreamController<int> _todaySteps = StreamController<int>.broadcast();
  Stream<int> get todayStepsStream => _todaySteps.stream;

  StreamSubscription<StepCount>? _subscription;
  Timer? _prefsPollTimer;
  bool _starting = false;
  bool _backgroundPollMode = false;

  int? lastRawSteps;
  int lastTodaySteps = 0;
  DateTime? lastEventAt;
  String? lastError;
  bool permissionGranted = false;
  bool sensorStarted = false;
  bool backgroundServiceActive = false;

  void Function(AndroidSensorStatus status)? onStatusChanged;

  AndroidSensorStatus get status => AndroidSensorStatus(
        permissionGranted: permissionGranted,
        sensorStarted: sensorStarted,
        receiving: isReceiving,
        backgroundPollMode: _backgroundPollMode,
        backgroundServiceActive: backgroundServiceActive,
        lastRawSteps: lastRawSteps,
        lastTodaySteps: lastTodaySteps,
        lastEventAt: lastEventAt,
        lastError: lastError,
      );

  bool get isReceiving {
    if (!permissionGranted || lastError != null) return false;
    if (_backgroundPollMode && backgroundServiceActive) return true;
    if (lastEventAt == null) return false;
    return DateTime.now().difference(lastEventAt!) <
        const Duration(minutes: 15);
  }

  void _emitStatus() {
    onStatusChanged?.call(status);
    StepCounterDiagnostics.log(status.debugLine);
  }

  Future<void> ensureListening() async {
    permissionGranted = await StepCounterPermissions.isActivityGranted();
    if (!permissionGranted) {
      lastError = 'Activity recognition permission not granted';
      _emitStatus();
      return;
    }

    backgroundServiceActive = await StepBackgroundService.isRunning();
    if (backgroundServiceActive) {
      await _releaseSensorSubscription();
      _backgroundPollMode = true;
      sensorStarted = true;
      lastError = null;
      _startPrefsPolling();
      await _refreshFromPrefs();
      _emitStatus();
      return;
    }

    _backgroundPollMode = false;
    _stopPrefsPolling();
    if (_subscription != null || _starting) return;

    _starting = true;
    try {
      lastError = null;
      sensorStarted = true;
      StepCounterDiagnostics.log('UI isolate: TYPE_STEP_COUNTER stream…');

      _subscription = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: _onError,
        cancelOnError: false,
      );
      _emitStatus();
    } finally {
      _starting = false;
    }
  }

  void _startPrefsPolling() {
    _prefsPollTimer?.cancel();
    _prefsPollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_refreshFromPrefs());
    });
  }

  void _stopPrefsPolling() {
    _prefsPollTimer?.cancel();
    _prefsPollTimer = null;
  }

  Future<void> _refreshFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      lastRawSteps = prefs.getInt(StepKeys.lastRawSteps);
      var cached = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
      if (!StepEngine.isPlausibleDailySteps(cached) && lastRawSteps != null) {
        cached = await StepEngine.repairAndroidBaseline(prefs, lastRawSteps!);
      }
      lastTodaySteps = cached;
      lastEventAt = DateTime.now();
      lastError = null;
      backgroundServiceActive = await StepBackgroundService.isRunning();

      if (!_todaySteps.isClosed) {
        _todaySteps.add(lastTodaySteps);
      }
      _emitStatus();
    } catch (e) {
      lastError = e.toString();
      _emitStatus();
    }
  }

  void _onStepCount(StepCount event) async {
    try {
      lastRawSteps = event.steps;
      lastEventAt = DateTime.now();
      lastError = null;

      final prefs = await SharedPreferences.getInstance();
      lastTodaySteps = await StepEngine.applyAndroidReading(prefs, event.steps);
      await StepEngine.writeDisplayCache(
        prefs,
        StepEngine.readDisplaySteps(prefs),
      );

      if (!_todaySteps.isClosed) {
        _todaySteps.add(lastTodaySteps);
      }
      _emitStatus();
    } catch (e, st) {
      StepCounterDiagnostics.logError('applyAndroidReading failed', e, st);
      lastError = e.toString();
      _emitStatus();
    }
  }

  void _onError(Object error) {
    lastError = error.toString();
    StepCounterDiagnostics.logError('stepCountStream error', error);
    _emitStatus();
  }

  Future<int> readTodaySteps({Duration timeout = const Duration(seconds: 12)}) async {
    await ensureListening();
    if (!permissionGranted) return await _cachedSteps();
    if (_backgroundPollMode) {
      await _refreshFromPrefs();
      return lastTodaySteps;
    }
    if (lastEventAt != null) return lastTodaySteps;
    try {
      return await todayStepsStream.first.timeout(timeout);
    } catch (e) {
      StepCounterDiagnostics.log('readTodaySteps timeout/fallback: $e');
      return await _cachedSteps();
    }
  }

  Future<int> _cachedSteps() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    lastTodaySteps = prefs.getInt(StepKeys.lastKnownSteps) ?? 0;
    return lastTodaySteps;
  }

  Future<void> _releaseSensorSubscription() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> stop() async {
    _stopPrefsPolling();
    await _releaseSensorSubscription();
    _backgroundPollMode = false;
    sensorStarted = false;
    _emitStatus();
  }

  /// Call after background service starts so UI stops competing for the sensor.
  Future<void> switchToBackgroundPollMode() async {
    await ensureListening();
  }
}

class AndroidSensorStatus {
  const AndroidSensorStatus({
    required this.permissionGranted,
    required this.sensorStarted,
    required this.receiving,
    required this.backgroundPollMode,
    required this.backgroundServiceActive,
    required this.lastTodaySteps,
    this.lastRawSteps,
    this.lastEventAt,
    this.lastError,
  });

  final bool permissionGranted;
  final bool sensorStarted;
  final bool receiving;
  final bool backgroundPollMode;
  final bool backgroundServiceActive;
  final int? lastRawSteps;
  final int lastTodaySteps;
  final DateTime? lastEventAt;
  final String? lastError;

  String get debugLine {
    final age = lastEventAt == null
        ? 'never'
        : '${DateTime.now().difference(lastEventAt!).inSeconds}s ago';
    final mode = backgroundPollMode ? 'bg-poll' : 'ui-stream';
    return 'mode=$mode perm=$permissionGranted receiving=$receiving '
        'bgService=$backgroundServiceActive raw=$lastRawSteps today=$lastTodaySteps '
        'lastEvent=$age err=${lastError ?? "none"}';
  }
}
