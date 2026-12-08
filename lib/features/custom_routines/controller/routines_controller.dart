// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/session/session_manager.dart';
import '../../../utils/performance_logger.dart';
import '../service/routines_service.dart';

class RoutinesController extends GetxController
    with GetTickerProviderStateMixin, SessionAware {
  late final RoutinesService _service;

  final routines = <Map<String, dynamic>>[].obs;
  final isLoading = true.obs;
  final isRefreshing = false.obs;

  String? userId;
  String? lastReloadToken;

  late AnimationController animationController;
  // Tracks whether onClose() has run. Async work (like fetchRoutines) can
  // resolve AFTER the controller is disposed, e.g. when the user navigates
  // away mid-fetch. Touching animationController in that window throws
  // "AnimationController.forward() called after AnimationController.dispose()".
  bool _disposed = false;

  @override
  void onInit() {
    super.onInit();
    try {
      _service = Get.find<RoutinesService>();
    } catch (e) {
      debugPrint(
          '[RoutinesController] RoutinesService not found in bindings, creating manually: $e');
      _service = RoutinesService(Get.find<APIClient>());
    }
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    getUserIdAndFetchRoutines();
  }

  @override
  void onClose() {
    _disposed = true;
    animationController.dispose();
    super.onClose();
  }

  /// Safely play the entry animation. Becomes a no-op if the controller has
  /// already been disposed (e.g. user navigated away while a fetch was in
  /// flight) so we never call forward() on a dead AnimationController.
  void _playEntryAnimation() {
    if (_disposed) return;
    try {
      animationController.forward(from: 0);
    } catch (e) {
      debugPrint('[RoutinesController] Animation skipped (disposed): $e');
    }
  }

  /// Handle session changes (user login/logout/switch)
  @override
  void onSessionChanged() {
    debugPrint(
        '[RoutinesController] Session changed, clearing data and refreshing');
    routines.clear();
    isLoading.value = true;
    getUserIdAndFetchRoutines();
  }

  /// Get user ID from shared preferences and fetch routines.
  ///
  /// Critical render path: read disk cache synchronously and drop the
  /// loading spinner immediately. A brand-new user has no routines yet
  /// — that's a valid empty state, NOT a loading state. The network
  /// refresh runs in the background.
  Future<void> getUserIdAndFetchRoutines({bool forceRefresh = false}) async {
    PerformanceLogger.start('My Routines Bootstrap');

    PerformanceLogger.start('Get User ID');
    final newUserId = Globals.sharedPreferences.getString('user_id');
    PerformanceLogger.end('Get User ID');

    final userIdChanged = userId != newUserId;
    userId = newUserId;

    if (userId == null) {
      isLoading.value = false;
      PerformanceLogger.end('My Routines Bootstrap');
      return;
    }

    // Hydrate from cache synchronously so we never block on the network.
    final cached = _readCachedRoutines(userId!);
    routines.value = cached;
    isLoading.value = false;
    if (cached.isNotEmpty) {
      _playEntryAnimation();
    }

    final shouldForce = userIdChanged || forceRefresh;
    // ignore: discarded_futures
    _refreshInBackground(forceRefresh: shouldForce);

    PerformanceLogger.end('My Routines Bootstrap');
  }

  List<Map<String, dynamic>> _readCachedRoutines(String uid) {
    final raw = Globals.sharedPreferences
        .getString('yoga_routines_created_by_${uid.trim()}');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) =>
                e is Map ? Map<String, dynamic>.from(e) : <String, dynamic>{})
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> _refreshInBackground({required bool forceRefresh}) async {
    if (userId == null) return;
    try {
      final list = await _service.fetchRoutines(userId!);
      if (_disposed) return;
      routines.value = list;
      _playEntryAnimation();
    } catch (e) {
      if (_disposed) return;
      debugPrint('[RoutinesController] background refresh failed: $e');
    }
  }

  /// Fetch routines from service.
  /// Pass [forceRefresh] true on pull-to-refresh to bypass cache.
  Future<void> fetchRoutines(String uid, {bool forceRefresh = false}) async {
    try {
      debugPrint('[RoutinesController] Fetching routines for user: $uid');

      final fetchedRoutines = await PerformanceLogger.measure(
        'Fetch Routines API',
        () => _service.fetchRoutinesCached(uid, awaitRefresh: forceRefresh),
      );

      // Bail out if the controller was disposed while the API call was in
      // flight (e.g. the user moved away from the page after registration).
      if (_disposed) {
        debugPrint(
            '[RoutinesController] Disposed during fetch — discarding result');
        return;
      }

      debugPrint(
          '[RoutinesController] Fetched ${fetchedRoutines.length} routines');
      routines.value = fetchedRoutines;
      _playEntryAnimation();
    } catch (e) {
      debugPrint('[RoutinesController] Error fetching routines: $e');
      if (_disposed) return;
      // Auth issues still surface — they require user action. Network
      // timeouts during a manual pull-to-refresh are silent now: the UI
      // already shows the cached list and a transient timeout
      // (especially right after registration when the backend may not
      // be reachable) shouldn't pop a red error.
      if (e.toString().contains('Authentication failed')) {
        final context = Get.context;
        if (context != null) {
          FlashSnackbar.show(
            context,
            message: 'Authentication error. Please log in again.',
            messageType: MessageType.error,
            duration: 3,
          );
        }
      }
    } finally {
      if (!_disposed) {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }
  }

  /// Refresh routines
  Future<void> refreshRoutines() async {
    if (userId != null) {
      isRefreshing.value = true;
      await fetchRoutines(userId!, forceRefresh: true);
    }
  }

  /// Delete a routine
  Future<void> deleteRoutine(int routineId) async {
    // Check if this is the selected routine
    final selectedRoutineId =
        Globals.sharedPreferences.getInt('selected_routine') ??
            Globals.sharedPreferences.getInt('selected_routine_id');

    final isActiveRoutine =
        selectedRoutineId != null && selectedRoutineId == routineId;

    if (isActiveRoutine) {
      final context = Get.context;
      if (context != null) {
        FlashSnackbar.show(
          context,
          message:
              'This routine is currently active. Please select a different routine before deleting this one.',
          messageType: MessageType.warning,
          duration: 3,
        );
      }
      return;
    }

    try {
      final success = await _service.deleteRoutine(routineId);

      if (success) {
        // Remove from list and trigger observable update
        routines.value = routines.where((r) {
          final rid = r['routine_yoga_id'] ?? r['routine_id'] ?? r['id'];
          return '$rid' != '$routineId';
        }).toList();

        final context = Get.context;
        if (context != null) {
          FlashSnackbar.show(
            context,
            message: 'Routine deleted successfully',
            messageType: MessageType.success,
            duration: 2,
          );
        }
      } else {
        final context = Get.context;
        if (context != null) {
          FlashSnackbar.show(
            context,
            message: 'Failed to delete routine',
            messageType: MessageType.error,
            duration: 3,
          );
        }
      }
    } catch (e) {
      debugPrint('[RoutinesController] Error deleting routine: $e');
      final context = Get.context;
      if (context != null) {
        FlashSnackbar.show(
          context,
          message: 'Network error while deleting routine',
          messageType: MessageType.error,
          duration: 3,
        );
      }
    }
  }

  /// Check for reload token changes
  void checkReloadToken(String? token) {
    
    if (token != null && token != lastReloadToken) {
      lastReloadToken = token;
      // Clear old data immediately to prevent flicker
      routines.clear();
      isLoading.value = true;
      if (userId != null) {
        fetchRoutines(userId!, forceRefresh: true);
      } else {
        getUserIdAndFetchRoutines();
      }
    } else {
      debugPrint(
          '[RoutinesController] Token unchanged or null, skipping reload');
    }
  }

  /// Extend routine end date
  Future<bool> extendRoutineEndDate(
    int routineId,
    String newEndDate,
    BuildContext context,
  ) async {
    try {
      debugPrint(
          '[RoutinesController] Extending routine $routineId to $newEndDate');
      await _service.extendRoutineEndDate(routineId, newEndDate);

      // Update local routine data if it exists
      final index = routines.indexWhere((r) {
        final rid = r['routine_yoga_id'] ?? r['routine_id'] ?? r['id'];
        return '$rid' == '$routineId';
      });

      if (index != -1) {
        routines[index]['end_date'] = newEndDate;
        routines.refresh();
      }

      // Update SharedPreferences if this is the selected routine
      final selectedRoutineId =
          Globals.sharedPreferences.getInt('selected_routine') ??
              Globals.sharedPreferences.getInt('selected_routine_id');

      if (selectedRoutineId == routineId) {
        final routineJson =
            Globals.sharedPreferences.getString('selectedRoutineJson');
        if (routineJson != null) {
          try {
            final routine = Map<String, dynamic>.from(
                (jsonDecode(routineJson) as Map).cast<String, dynamic>());
            routine['end_date'] = newEndDate;
            await Globals.sharedPreferences
                .setString('selectedRoutineJson', jsonEncode(routine));
          } catch (e) {
            debugPrint('[RoutinesController] Error updating routine JSON: $e');
          }
        }
      }

      FlashSnackbar.show(
        context,
        message: 'Routine extended successfully to $newEndDate',
        messageType: MessageType.success,
        duration: 3,
      );

      return true;
    } catch (e) {
      debugPrint('[RoutinesController] Error extending routine: $e');
      FlashSnackbar.show(
        context,
        message: 'Failed to extend routine. Please try again.',
        messageType: MessageType.error,
        duration: 3,
      );
      return false;
    }
  }
}
