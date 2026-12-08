// token_storage.dart
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:device_info_plus/device_info_plus.dart';

class TokenStorage {
  // Keys
  static const String _kAccess = 'access_token';
  static const String _kRefresh = 'refresh_token';
  static const String _kLastSavedAt = 'access_refresh_last_saved_at';
  static const String _kDeviceId = 'device_id';

  // Platform options
  static const AndroidOptions _android = AndroidOptions(
    encryptedSharedPreferences: true,
  );
  static const IOSOptions _ios = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock,
  );

  // Single storage instance with platform options
  final FlutterSecureStorage _storage =
      const FlutterSecureStorage(aOptions: _android, iOptions: _ios);

  // In-memory flag to temporarily suppress interceptor-triggered navigation
  // during known registration/login flows. This is NOT persisted.
  // Make this static so suppression is shared across multiple
  // TokenStorage instances (some code creates TokenStorage() directly),
  // ensuring suppression is effective app-wide.
  static bool _suppressNavigation = false;

  // Save both tokens atomically
  Future<void> save({required String access, required String refresh}) async {
    try {
      await _storage.write(key: _kAccess, value: access);
      await _storage.write(key: _kRefresh, value: refresh);
      // Record timestamp of successful token save to help avoid
      // race conditions where network interceptor may navigate to
      // login immediately after a registration flow that also
      // just saved tokens.
      final now = DateTime.now().millisecondsSinceEpoch.toString();
      await _storage.write(key: _kLastSavedAt, value: now);
    } catch (e) {
      try {} catch (_) {}
      await clear();
      rethrow;
    }
  }

  // Update only access token
  Future<void> saveAccess(String access) async {
    await _storage.write(key: _kAccess, value: access);
  }

  // Read access token directly from secure storage
  Future<String?> readAccess() async {
    try {
      return await _storage.read(key: _kAccess);
    } catch (e) {
      debugPrint('TokenStorage.readAccess() -> Error: $e');
      return null;
    }
  }

  // Read refresh token directly from secure storage
  Future<String?> readRefresh() async {
    try {
      return await _storage.read(key: _kRefresh);
    } catch (e) {
      debugPrint('TokenStorage.readRefresh() -> Error: $e');
      return null;
    }
  }

  // Presence check
  Future<bool> hasTokens() async {
    final a = await readAccess();
    final r = await readRefresh();
    return (a != null && a.isNotEmpty && r != null && r.isNotEmpty);
  }

  // Clears only auth tokens
  Future<void> clear() async {
    debugPrint('TokenStorage.clear() -> Clearing tokens');

    try {
      await _storage.delete(key: _kAccess);
      await _storage.delete(key: _kRefresh);
      await _storage.delete(key: _kLastSavedAt);
    } catch (e) {
      debugPrint('TokenStorage.clear() -> Error deleting from storage: $e');
    }
  }

  // Optional: wipe all in this namespace
  Future<void> clearAll() async {
    try {
      await _storage.deleteAll();
    } catch (e) {
      debugPrint('TokenStorage.clearAll() -> Error: $e');
    }
  }

  /// Temporarily suppress navigation to login triggered by the interceptor.
  /// Use sparingly and always ensure to unset after the operation completes.
  void setSuppressNavigation(bool value) {
    // Use static field so all instances observe the same flag.
    TokenStorage._suppressNavigation = value;
  }

  /// Returns the current in-memory suppression flag.
  bool getSuppressNavigation() => TokenStorage._suppressNavigation;

  /// Runs [work] with navigation suppression enabled, ensuring the
  /// suppression flag is always cleared afterwards.
  Future<T> runWithSuppression<T>(Future<T> Function() work) async {
    setSuppressNavigation(true);
    try {
      return await work();
    } finally {
      setSuppressNavigation(false);
      try {} catch (_) {}
    }
  }

  // Device ID management - Permanent hardware-based ID
  Future<String?> readDeviceId() => _storage.read(key: _kDeviceId);

  Future<void> saveDeviceId(String deviceId) =>
      _storage.write(key: _kDeviceId, value: deviceId);

  /// Gets or creates a PERMANENT device ID based on hardware identifiers.
  /// This ID persists across app uninstalls/reinstalls on the same device.
  ///
  /// Android: Uses Android ID (persists until factory reset)
  /// iOS: Uses identifierForVendor (persists until all apps from vendor uninstalled)
  Future<String> getOrCreateDeviceId() async {
    // First check if we have stored device_id (for caching)
    final existing = await readDeviceId();
    if (existing != null && existing.isNotEmpty) return existing;

    // Generate hardware-based permanent device ID
    final deviceId = await _generateHardwareDeviceId();
    await saveDeviceId(deviceId);
    return deviceId;
  }

  /// Generates a permanent device ID based on hardware identifiers
  Future<String> _generateHardwareDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (Platform.isAndroid) {
        // Android ID - Unique to each device, persists across app reinstalls
        // Only changes on factory reset
        final androidInfo = await deviceInfo.androidInfo;
        final androidId = androidInfo.id; // Previously called "androidId"
        return 'android_$androidId';
      } else if (Platform.isIOS) {
        // identifierForVendor - Unique per device per vendor
        // Persists across reinstalls until ALL apps from same vendor are uninstalled
        final iosInfo = await deviceInfo.iosInfo;
        final vendorId = iosInfo.identifierForVendor;

        if (vendorId != null && vendorId.isNotEmpty) {
          return 'ios_$vendorId';
        } else {
          // Fallback if identifierForVendor is null (rare edge case)
          return _generateFallbackId();
        }
      }

      // Fallback for other platforms (Web, Desktop, etc.)
      return _generateFallbackId();
    } catch (e) {
      // If hardware ID retrieval fails, use fallback
      return _generateFallbackId();
    }
  }

  /// Fallback random ID generator (used only if hardware ID fails)
  String _generateFallbackId() {
    final rnd = Random();
    final seed = DateTime.now().microsecondsSinceEpoch ^ rnd.nextInt(1 << 32);
    return 'fallback_${seed.toRadixString(16)}';
  }

  // Optional legacy migration (constructor-less storage)
  static const FlutterSecureStorage _legacy = FlutterSecureStorage();

  Future<void> migrateFromLegacyIfNeeded() async {
    try {
      final legacyAccess = await _legacy.read(key: _kAccess);
      final legacyRefresh = await _legacy.read(key: _kRefresh);
      final legacyDeviceId = await _legacy.read(key: _kDeviceId);
      final hasCurrent = await hasTokens();
      if (!hasCurrent && legacyAccess != null && legacyRefresh != null) {
        await save(access: legacyAccess, refresh: legacyRefresh);
        await _legacy.delete(key: _kAccess);
        await _legacy.delete(key: _kRefresh);
      }
      final currentDev = await readDeviceId();
      if ((currentDev == null || currentDev.isEmpty) &&
          legacyDeviceId != null &&
          legacyDeviceId.isNotEmpty) {
        await saveDeviceId(legacyDeviceId);
        await _legacy.delete(key: _kDeviceId);
      }
    } catch (_) {
      // Best effort
    }
  }

  /// Returns the timestamp (ms since epoch) when tokens were last saved,
  /// or null if unknown.
  Future<int?> readLastSavedAtMillis() async {
    try {
      final v = await _storage.read(key: _kLastSavedAt);
      if (v == null || v.isEmpty) return null;
      return int.tryParse(v);
    } catch (_) {
      return null;
    }
  }

  /// Returns true if tokens were saved within the given [duration].
  Future<bool> wasSavedWithin(Duration duration) async {
    try {
      final millis = await readLastSavedAtMillis();
      if (millis == null) return false;
      final then = DateTime.fromMillisecondsSinceEpoch(millis);
      return DateTime.now().difference(then) <= duration;
    } catch (_) {
      return false;
    }
  }
}
