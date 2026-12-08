import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../features/custom_routines/controller/my_routines_controller.dart';
import '../../../features/custom_routines/controller/routines_controller.dart';
import '../shell/home_shell_controller.dart';
import '../../../features/yoga/camera_view/controllers/camera_view_controller.dart';
import '../../../features/yoga/camera_view/controllers/feedback_suggestion_controller.dart';
import '../../../features/yoga/yoga_calculation/calculation_controller.dart';
import '../../../features/home_screen/controller/home_controller.dart';
import '../../../features/home_screen/controller/routine_progress_controller.dart';
import '../../../features/home_screen/controller/yoga_detail_controller.dart';
import '../../../features/subscription/controller/pro_approval_controller.dart';
import '../../../widgets/drawer/controllers/drawer_controller.dart';

/// Helper class to clear all user-specific controllers on logout/delete account
/// This prevents stale data from appearing when a new user logs in.
///
/// IMPORTANT: most of these controllers are registered in `global_bindings.dart`
/// via `Get.lazyPut<T>(...)` (i.e. by **type**, not tag). `Get.delete(tag: ...)`
/// is a no-op for type-registered controllers, so we must call
/// `Get.delete<T>(force: true)` with a static type. Mixing the two led to a
/// long-lived bug where stale state (e.g. an empty `state.days` from a /day
/// timeout, or a stale "Guest" username) survived logout and surfaced after
/// the next sign-in.
class ControllerCleanup {
  static void clearAllUserData() {
    int clearedCount = 0;

    // Type-based deletion — these match how the controllers are actually
    // registered in `global_bindings.dart`.
    if (_deleteByType<HomeController>()) clearedCount++;
    if (_deleteByType<RoutinesController>()) clearedCount++;
    if (_deleteByType<RoutineProgressController>()) clearedCount++;
    if (_deleteByType<MyRoutinesController>()) clearedCount++;
    if (_deleteByType<YogaDetailController>()) clearedCount++;
    if (_deleteByType<CalculationController>()) clearedCount++;
    if (_deleteByType<CameraViewController>()) clearedCount++;
    if (_deleteByType<FeedbackSuggestionsController>()) clearedCount++;
    if (_deleteByType<HomeShellController>()) clearedCount++;
    if (_deleteByType<DrawerControllerX>()) clearedCount++;
    if (_deleteByType<ProApprovalController>()) clearedCount++;

    // Legacy tag-based cleanup — kept as a defensive safety net for any
    // controller that may be registered with `Get.put(... tag: 'X')`
    // somewhere in the codebase. These are no-ops for type-registered
    // controllers but harmless.
    _clearByTag('CustomRoutineController');
    _clearByTag('YogaCategoryController');
    _clearByTag('YogaCategorySelectionController');
    _clearByTag('YogaController');

    debugPrint('ControllerCleanup: cleared $clearedCount controllers');
  }

  static bool _deleteByType<T>() {
    try {
      if (Get.isRegistered<T>()) {
        Get.delete<T>(force: true);
        return true;
      }
    } catch (e) {
      debugPrint('ControllerCleanup: failed to delete $T: $e');
    }
    return false;
  }

  static void _clearByTag(String name) {
    try {
      Get.delete(tag: name, force: true);
    } catch (_) {}
  }
}
