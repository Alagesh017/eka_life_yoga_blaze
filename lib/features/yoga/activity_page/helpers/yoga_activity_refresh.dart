import 'package:get/get.dart';

/// Bumped when a yoga session is saved so the Activity tab can reload history.
class YogaActivityRefresh {
  YogaActivityRefresh._();

  static final RxInt generation = 0.obs;

  static void notifySessionSaved() {
    generation.value++;
  }
}