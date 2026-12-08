import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../config/globals.dart';

/// Global session manager to handle user session changes
/// Notifies all controllers when user logs in/out or changes
class SessionManager extends GetxService {
  // Current user ID
  final RxnString currentUserId = RxnString();

  // Session change listeners
  final _listeners = <String, VoidCallback>{};

  @override
  void onInit() {
    super.onInit();
    _initializeUserId();
  }

  /// Initialize user ID from SharedPreferences
  void _initializeUserId() {
    final userId = Globals.sharedPreferences.getString('user_id');
    currentUserId.value = userId;
  }

  /// Update current user session and save to SharedPreferences
  /// Call this after login/registration
  Future<void> updateSessionWithPrefs(String? userId) async {
    final oldUserId = currentUserId.value;

    if (userId != null && userId.isNotEmpty) {
      await Globals.sharedPreferences.setString('user_id', userId);
    } else {
      await Globals.sharedPreferences.remove('user_id');
    }

    if (oldUserId != userId) {
      currentUserId.value = userId;

      // Notify all listeners
      _notifyListeners();
    }
  }

  /// Update current user session
  /// Call this after login/registration
  void updateSession(String? userId) {
    final oldUserId = currentUserId.value;

    if (oldUserId != userId) {
      currentUserId.value = userId;

      // Notify all listeners
      _notifyListeners();
    }
  }

  /// Clear session (logout)
  void clearSession() {
    debugPrint(
        '[SessionManager] Clearing session for user: ${currentUserId.value}');
    currentUserId.value = null;
    _notifyListeners();
  }

  /// Register a listener for session changes
  /// Returns a key that can be used to unregister
  String registerListener(VoidCallback callback) {
    final key = DateTime.now().millisecondsSinceEpoch.toString();
    _listeners[key] = callback;
    debugPrint(
        '[SessionManager] Registered listener: $key (${_listeners.length} total)');
    return key;
  }

  /// Unregister a listener
  void unregisterListener(String key) {
    _listeners.remove(key);
    debugPrint(
        '[SessionManager] Unregistered listener: $key (${_listeners.length} remaining)');
  }

  /// Notify all listeners of session change
  void _notifyListeners() {
    debugPrint('[SessionManager] Notifying ${_listeners.length} listeners');
    for (final callback in _listeners.values) {
      try {
        callback();
      } catch (e) {
        debugPrint('[SessionManager] Error notifying listener: $e');
      }
    }
  }

  /// Check if user ID has changed since last check
  bool hasUserChanged(String? lastKnownUserId) {
    return currentUserId.value != lastKnownUserId;
  }
}

/// Mixin for controllers that need to handle session changes
mixin SessionAware on GetxController {
  String? _listenerKey;
  String? _lastKnownUserId;

  SessionManager get _sessionManager => Get.find<SessionManager>();

  /// Called when session changes (user login/logout/switch)
  /// Override this in your controller to handle session changes
  void onSessionChanged();

  @override
  void onInit() {
    super.onInit();
    _lastKnownUserId = _sessionManager.currentUserId.value;
    _listenerKey = _sessionManager.registerListener(_handleSessionChange);
    debugPrint('[$runtimeType] Registered for session changes');
  }

  @override
  void onClose() {
    if (_listenerKey != null) {
      _sessionManager.unregisterListener(_listenerKey!);
      debugPrint('[$runtimeType] Unregistered from session changes');
    }
    super.onClose();
  }

  void _handleSessionChange() {
    final newUserId = _sessionManager.currentUserId.value;
    if (_lastKnownUserId != newUserId) {
      debugPrint(
          '[$runtimeType] User changed: $_lastKnownUserId → $newUserId');
      _lastKnownUserId = newUserId;
      onSessionChanged();
    }
  }

  /// Check if current user matches expected user
  bool isCurrentUser(String? userId) {
    return _sessionManager.currentUserId.value == userId;
  }
}
