import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../step_counter_home_bootstrap.dart';

/// Background step service toggle for App Settings (Android).
class StepCounterBackgroundSettingsTile extends StatefulWidget {
  const StepCounterBackgroundSettingsTile({super.key});

  @override
  State<StepCounterBackgroundSettingsTile> createState() =>
      _StepCounterBackgroundSettingsTileState();
}

class _StepCounterBackgroundSettingsTileState
    extends State<StepCounterBackgroundSettingsTile> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!Platform.isAndroid) return;
      StepCounterHomeBootstrap.controller().ensureStarted();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) return const SizedBox.shrink();

    final textColor = HomeScreenTheme.bodyText(context);
    final muted = HomeScreenTheme.mutedText(context);
    final ctrl = StepCounterHomeBootstrap.controller();

    return Obx(() {
      final on = ctrl.bgRunning.value;
      final granted = ctrl.permissionGranted.value;
      return SwitchListTile(
        title: Text(
          'Background step service',
          style: GoogleFonts.poppins(fontSize: 14, color: textColor),
        ),
        subtitle: Text(
          !granted
              ? 'Allow activity recognition on the Steps screen first'
              : on
                  ? 'Counts steps when the app is closed'
                  : 'Off — enable to count steps in background',
          style: GoogleFonts.poppins(fontSize: 12, color: muted),
        ),
        value: on,
        onChanged: granted ? (v) => ctrl.onBackgroundServiceToggle(v) : null,
        activeTrackColor: AppColors.primaryColor.withValues(alpha: 0.35),
        activeColor: AppColors.primaryColor,
      );
    });
  }
}
