import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'step_counter_diagnostics.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';
import 'step_tracker.dart';

const String _kChannelId = 'step_counter_channel';
const int _kForegroundNotifId = 889;

// ═════════════════════════════════════════════════════════════════════════════
//  ANDROID — background isolate (runs as a real foreground service, so it
//  survives the app being swiped away).
// ═════════════════════════════════════════════════════════════════════════════
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  if (service is AndroidServiceInstance) {
    try {
      service.setForegroundNotificationInfo(
        title: 'Eka Life Yoga',
        content: 'Step tracking active',
      );
      await service.setAsForegroundService();
    } catch (e) {
      debugPrint('[StepBgService] onStart foreground: $e');
    }
  }

  StreamSubscription<StepCount>? stepSub;
  var foregroundNotifPinned = false;

  final prefs = await SharedPreferences.getInstance();
  await StepEngine.maintainDailyState(prefs);
  var bgEnabled = prefs.getBool(StepKeys.bgEnabled) ?? false;

  /// Android requires a foreground notification while the service runs.
  /// We set it once (no flutter_local_notifications alerts).
  void pinForegroundNotification() {
    if (service is! AndroidServiceInstance || foregroundNotifPinned) return;
    foregroundNotifPinned = true;
    service.setForegroundNotificationInfo(
      title: 'Eka Life Yoga',
      content: 'Step tracking active',
    );
  }

  StreamSubscription<StepCount> startStream() {
    return Pedometer.stepCountStream.listen(
      (event) async {
        final p = await SharedPreferences.getInstance();
        await StepEngine.maintainDailyState(p);
        await StepEngine.applyAndroidReading(p, event.steps);
        final display = StepEngine.readDisplaySteps(p);
        await StepEngine.writeDisplayCache(p, display);
        pinForegroundNotification();
      },
      onError: (_) {},
    );
  }

  // NOTE: the service now ALWAYS tracks + syncs while enabled, even when the
  // step page is open. The old "page open => pause service" handshake broke
  // when the app was swiped away (the "closed" message never arrived, so the
  // service stayed paused forever). Both sides write identical values through
  // StepEngine, so running them together is safe.

  service.on('settings_changed').listen((_) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    bgEnabled = p.getBool(StepKeys.bgEnabled) ?? false;
    if (!bgEnabled) {
      await stepSub?.cancel();
      stepSub = null;
    } else {
      stepSub ??= startStream();
    }
  });

  service.on('stop').listen((_) async {
    await stepSub?.cancel();
    await service.stopSelf();
  });

  if (bgEnabled) {
    stepSub = startStream();
    pinForegroundNotification();
  }

  var lastSync = DateTime.fromMillisecondsSinceEpoch(0);
  Timer.periodic(const Duration(seconds: 15), (_) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    bgEnabled = p.getBool(StepKeys.bgEnabled) ?? false;
    if (!bgEnabled) {
      await stepSub?.cancel();
      stepSub = null;
      return;
    }

    stepSub ??= startStream();

    // Midnight rollover while the foreground service is alive (≤15s after 00:00).
    await StepEngine.maintainDailyState(p);

    final syncMinutes = (p.getInt(StepKeys.bgSyncMinutes) ?? 10).clamp(1, 60);
    final now = DateTime.now();
    if (now.difference(lastSync).inMinutes >= syncMinutes) {
      await _syncToBackend();
      lastSync = now;
    }
  });
}

// ═════════════════════════════════════════════════════════════════════════════
//  iOS
//  • onForeground : nothing to run – the page polls CoreMotion itself.
//  • onBackground : called by iOS "background fetch" (OS decides when,
//                   ~30 s budget). We read CoreMotion steps and sync to backend.
//  iOS NEVER relaunches an app the user force-quit; in that case the numbers
//  are caught up from CoreMotion the next time the app opens.
// ═════════════════════════════════════════════════════════════════════════════
@pragma('vm:entry-point')
Future<bool> _onIosForeground(ServiceInstance service) async {
  service.on('stop').listen((_) => service.stopSelf());
  return true;
}

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    final prefs = await SharedPreferences.getInstance();
    await StepEngine.maintainDailyState(prefs);
    if (!(prefs.getBool(StepKeys.bgEnabled) ?? false)) return true;

    await StepTracker().getTodaySteps();
    await _syncToBackend();
  } catch (e) {
    debugPrint('[StepBgService] iOS background error: $e');
  }
  return true;
}

// ═════════════════════════════════════════════════════════════════════════════
//  Backend sync (shared by Android + iOS isolates)
// ═════════════════════════════════════════════════════════════════════════════
Future<void> _syncToBackend() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await StepEngine.maintainDailyState(prefs);
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );

    final userId = prefs.getString('user_id');
    final accessToken = await secureStorage.read(key: 'access_token');
    final baseUrl = prefs.getString(StepKeys.apiBaseUrl);

    if (userId == null || userId.isEmpty) return;
    if (accessToken == null || accessToken.isEmpty) return;
    if (baseUrl == null || baseUrl.isEmpty) return;

    final now = DateTime.now();
    final todayKey = StepEngine.todayKey(now);

    final displaySteps = StepEngine.readDisplaySteps(prefs);
    final lastSynced = prefs.getInt(StepKeys.lastSyncedSteps) ?? -1;
    final minDelta = (prefs.getInt(StepKeys.bgMinSyncStepDelta) ?? 25).clamp(0, 1000);
    if (lastSynced >= 0 && (displaySteps - lastSynced).abs() < minDelta) return;

    final goal = prefs.getInt(StepKeys.goal) ?? 10000;
    final formattedDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final offset = now.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final tzH = offset.inHours.abs().toString().padLeft(2, '0');
    final tzM = offset.inMinutes.remainder(60).abs().toString().padLeft(2, '0');

    final body = jsonEncode({
      'user_id': userId,
      'date': formattedDate,
      'timezone': '$sign$tzH:$tzM',
      'steps': displaySteps,
      'goal': goal,
      'distance_km': displaySteps * 0.000762,
      'calories': displaySteps * 0.04,
      'active_minutes': (displaySteps / 100).round(),
    });

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(Uri.parse('$baseUrl/step_data'));
      request.headers.set('Content-Type', 'application/json');
      request.headers.set('Authorization', 'Bearer $accessToken');
      request.write(body);
      final response = await request.close();
      await response.drain();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        await prefs.setInt(StepKeys.lastSyncedSteps, displaySteps);
        await prefs.setInt(StepKeys.serverSteps, displaySteps);
        await prefs.setString(StepKeys.serverStepsDate, todayKey);
      }
    } finally {
      client.close();
    }
  } catch (e) {
    debugPrint('[StepBgService] syncToBackend error: $e');
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Public API (main isolate)
// ═════════════════════════════════════════════════════════════════════════════
class StepBackgroundService extends GetxService {
  static final _service = FlutterBackgroundService();

  /// Call once from main() (after WidgetsFlutterBinding.ensureInitialized()).
  static Future<void> initialize() async {
    await _ensureAndroidNotificationChannel();
    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        autoStartOnBoot: true, // resume tracking after phone reboot
        isForegroundMode: true, // <- THIS is what keeps it alive when app is killed
        notificationChannelId: _kChannelId,
        initialNotificationTitle: 'Eka Life Yoga',
        initialNotificationContent: 'Step tracking active',
        foregroundServiceNotificationId: _kForegroundNotifId,
        foregroundServiceTypes: [AndroidForegroundType.health],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onIosForeground,
        onBackground: _onIosBackground,
      ),
    );
  }

  /// Android 8+ requires a valid channel before [startForeground] (avoids crash).
  static Future<void> _ensureAndroidNotificationChannel() async {
    if (!Platform.isAndroid) return;
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _kChannelId,
              'Step tracking',
              description: 'Shown while steps are counted in the background',
              importance: Importance.low,
              playSound: false,
              enableVibration: false,
              showBadge: false,
            ),
          );
    } catch (e) {
      debugPrint('[StepBgService] notification channel: $e');
    }
  }

  /// Start background tracking (call after permissions are granted).
  static Future<bool> start() async {
    final prefs = await SharedPreferences.getInstance();
    if (Platform.isAndroid &&
        !await StepCounterPermissions.canPostStepForegroundNotification()) {
      StepCounterDiagnostics.log(
        'foreground service skipped (allow notifications first)',
      );
      return false;
    }
    await prefs.setBool(StepKeys.bgEnabled, true);
    try {
      await _ensureAndroidNotificationChannel();
      if (!await _service.isRunning()) {
        await _service.startService();
      }
      _service.invoke('settings_changed');
      return await isRunning();
    } catch (e, st) {
      StepCounterDiagnostics.logError('startService failed', e, st);
      await prefs.setBool(StepKeys.bgEnabled, false);
      return false;
    }
  }

  static Future<void> stop() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StepKeys.bgEnabled, false);
    _service.invoke('settings_changed');
    _service.invoke('stop');
  }

  static Future<bool> isRunning() => _service.isRunning();

  // Kept for compatibility with the page; the service no longer pauses itself.
  static void notifyPageOpen() => _service.invoke('steppage_open');
  static void notifyPageClosed() => _service.invoke('steppage_closed');
  static void notifySettingsChanged() => _service.invoke('settings_changed');

  static Future<void> saveApiBaseUrl(String baseUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StepKeys.apiBaseUrl, baseUrl);
  }

  static Future<void> resetBase() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(StepKeys.baseInitialized);
    await prefs.remove(StepKeys.baseSteps);
    await prefs.remove(StepKeys.baseDate);
    await prefs.remove(StepKeys.lastRawSteps);
    await prefs.setInt(StepKeys.carrySteps, 0);
    await prefs.setInt(StepKeys.lastKnownSteps, 0);
  }

  /// After login / cold start: catch up iOS CoreMotion + start Android FG service.
  static Future<void> restoreIfEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    await StepEngine.maintainDailyState(prefs);
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final userId = prefs.getString('user_id') ?? '';
    if (!isLoggedIn || userId.isEmpty) return;

    if (!await StepCounterPermissions.isActivityGranted()) return;

    if (Platform.isIOS) {
      await StepTracker().getTodaySteps();
      await _syncToBackend();
    }

    final bgWasOn = prefs.getBool(StepKeys.bgEnabled) ?? false;
    if (bgWasOn) {
      await ensureTrackingAfterPermission();
    }
  }

  /// Starts background tracking unless the user explicitly disabled it.
  ///
  /// Pass [optIn] true when the user opens the Steps screen (first enable).
  /// Avoid calling with [optIn] from home/login so we don't crash before UI is ready.
  static Future<void> ensureTrackingAfterPermission({bool optIn = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(StepKeys.bgUserDisabled) ?? false) {
      StepCounterDiagnostics.log('background tracking skipped (user disabled)');
      return;
    }
    if (!await StepCounterPermissions.isActivityGranted()) return;

    final consented = prefs.getBool(StepKeys.bgRuntimeConsented) ?? false;
    final wasEnabled = prefs.getBool(StepKeys.bgEnabled) ?? false;
    if (!consented && !optIn) return;
    if (!wasEnabled && !optIn) return;

    if (Platform.isAndroid &&
        !await StepCounterPermissions.canPostStepForegroundNotification()) {
      StepCounterDiagnostics.log(
        'background tracking blocked (notification permission)',
      );
      return;
    }

    final started = await start();
    if (started && optIn) {
      await prefs.setBool(StepKeys.bgRuntimeConsented, true);
    }
    if (started) {
      StepCounterDiagnostics.log('background step service started');
    } else {
      StepCounterDiagnostics.log('background step service failed to start');
    }
  }
}
