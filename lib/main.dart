import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';

import 'app/core/auth/app_session_bootstrap.dart';
import 'app/core/config/env_config.dart';
import 'app/core/config/global_bindings.dart';
import 'app/core/config/globals.dart';
import 'app/core/config/native_splash_dismiss.dart';
import 'app/core/controllers/app_theme_controller.dart';
import 'core/theme/app_theme.dart';
import 'app/core/navigation/app_entry_page.dart';
import 'features/yoga_blaze/camera/yoga_blaze_camera_bootstrap.dart';
import 'widgets/safe_area/feature_safe_body.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await AppEnvironment.setup();
  await Globals.initializeAll();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  GlobalBindings().dependencies();
  await AppSessionBootstrap.restoreOnColdStart();
  unawaited(YogaBlazeCameraBootstrap.ensureInitialized());
  runApp(const EkaLifeYogaApp());
  NativeSplashDismiss.schedule();
}

class EkaLifeYogaApp extends StatelessWidget {
  const EkaLifeYogaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<AppThemeController>();
    return Obx(
      () => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: Globals.materialKey,
        title: 'Eka Life Yoga',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeController.themeMode,
        defaultTransition: Transition.noTransition,
        transitionDuration: Duration.zero,
        builder: (context, child) {
          return FeatureSafeBody(
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: const AppEntryPage(),
      ),
    );
  }
}