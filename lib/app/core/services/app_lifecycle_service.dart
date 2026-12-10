import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../features/step_counter/step_counter_lifecycle.dart';

/// App lifecycle observer (step counter resume sync — Educer parity).
class AppLifecycleService extends GetxService with WidgetsBindingObserver {
  Future<AppLifecycleService> init() async {
    WidgetsBinding.instance.addObserver(this);
    return this;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(StepCounterLifecycle.onAppResumed());
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}