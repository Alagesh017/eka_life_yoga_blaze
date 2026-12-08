import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../../styles/themes/app_colors.dart';
import '../service/my_routines_service.dart';

class MyRoutinesController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final MyRoutinesService myRoutinesService = Get.find();

  // Observable state
  final RxList<Map<String, dynamic>> routines = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isRefreshing = false.obs;
  final Rxn<String> userId = Rxn<String>();
  final RxString lastReloadToken = ''.obs;

  late AnimationController animationController;

  final List<LinearGradient> avatarGradients = const [
    LinearGradient(colors: [AppColors.tealStart, AppColors.tealMid]),
    LinearGradient(colors: [AppColors.secondaryColor, AppColors.primaryColor]),
    LinearGradient(colors: [AppColors.deepTeal, AppColors.tealMid]),
    LinearGradient(colors: [AppColors.tealMid, AppColors.tealEnd]),
    LinearGradient(colors: [AppColors.tealEnd, AppColors.tealMid]),
  ];

  void initializeAnimation(TickerProvider vsync) {
    animationController = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void onInit() {
    super.onInit();
    getUserIdAndFetchRoutines();
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

  Future<void> getUserIdAndFetchRoutines() async {
    userId.value = Globals.sharedPreferences.getString('user_id');

    if (userId.value == null) {
      isLoading.value = false;
      return;
    }

    // Critical render path: read cache (instant) and stop the spinner
    // immediately. A brand-new user has no routines yet — that's a
    // valid empty state, not a "loading" state. The background fetch
    // populates the list when the server responds.
    final cached = _readCachedRoutines(userId.value!);
    routines.value = cached;
    isLoading.value = false;

    // ignore: discarded_futures
    _refreshRoutinesInBackground();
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

  Future<void> _refreshRoutinesInBackground() async {
    if (userId.value == null) return;
    try {
      final list =
          await myRoutinesService.fetchRoutines(userId: userId.value!);
      routines.value = list;
      if (animationController.isCompleted || animationController.isDismissed) {
        animationController.forward(from: 0);
      }
    } catch (e) {
      debugPrint('[MyRoutinesController] background refresh failed: $e');
    }
  }

  /// Pull-to-refresh — explicitly waits for the network and shows the
  /// pull-spinner so the user gets clear feedback this is a manual action.
  Future<void> fetchRoutines({bool forceRefresh = false}) async {
    if (userId.value == null) return;

    try {
      final list = await myRoutinesService.fetchRoutinesCached(
        userId: userId.value!,
        awaitRefresh: forceRefresh,
      );

      routines.value = list;
      debugPrint('Fetched ${list.length} routines');

      if (animationController.isCompleted || animationController.isDismissed) {
        animationController.forward(from: 0);
      }
    } catch (e) {
      debugPrint('Error fetching routines: $e');
      // Pull-to-refresh failures are non-critical — UI already shows
      // whatever data we have. Avoid red error toasts on a transient
      // backend timeout right after registration.
    } finally {
      isLoading.value = false;
      isRefreshing.value = false;
    }
  }

  Future<void> refreshRoutines() async {
    if (userId.value == null) return;
    isRefreshing.value = true;
    await fetchRoutines(forceRefresh: true);
  }

  Future<void> deleteRoutine(int routineId, BuildContext context) async {
    try {
      await myRoutinesService.deleteRoutine(routineId: routineId);

      routines.removeWhere((r) {
        final rid = r['routine_yoga_id'] ?? r['routine_id'] ?? r['id'];
        return '$rid' == '$routineId';
      });

      // Keep disk cache aligned with server so the next screen open does not
      // briefly resurrect a deleted routine from stale SharedPreferences.
      try {
        await myRoutinesService.fetchRoutines(userId: userId.value!);
      } catch (_) {}

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Routine deleted'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.green600,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error deleting routine: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete routine'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.red600,
          ),
        );
      }
    }
  }

  Future<void> prepareEditRoutine(Map<String, dynamic> routine) async {
    await Globals.sharedPreferences.setBool("isEdit", true);
    await Globals.sharedPreferences.setString("data", json.encode(routine));
  }

  void prepareCreateRoutine() {
    Globals.sharedPreferences.remove("data");
    Globals.sharedPreferences.remove("isEdit");
  }

  void handleReloadToken(String? token) {
    if (token != null && token != lastReloadToken.value) {
      lastReloadToken.value = token;
      if (userId.value != null) {
        isRefreshing.value = true;
        fetchRoutines();
      } else {
        getUserIdAndFetchRoutines();
      }
    }
  }
}
