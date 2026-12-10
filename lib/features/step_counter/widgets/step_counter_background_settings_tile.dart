import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../step_counter_home_bootstrap.dart';

/// Health Connect permissions in App Settings (incl. refresh).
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
      StepCounterHomeBootstrap.controller().ensureStarted();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textColor = HomeScreenTheme.bodyText(context);
    final muted = HomeScreenTheme.mutedText(context);
    final accent = HomeScreenTheme.tabSelected(context);
    final ctrl = StepCounterHomeBootstrap.controller();

    return Obx(() {
      final granted = ctrl.permissionGranted.value;
      final ready = ctrl.healthPlatformReady.value;
      final source = ctrl.trackingSourceLabel.value;

      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                Platform.isAndroid ? 'Health Connect access' : 'Apple Health access',
                style: GoogleFonts.poppins(fontSize: 14, color: textColor),
              ),
              subtitle: Text(
                !granted
                    ? 'Tap refresh below to allow activity & health steps'
                    : ready
                        ? 'Source: $source'
                        : Platform.isAndroid
                            ? 'Install Health Connect for steps while the app is closed'
                            : 'Health data enabled',
                style: GoogleFonts.poppins(fontSize: 12, color: muted),
              ),
              value: granted && (Platform.isIOS || ready),
              onChanged: null,
              activeTrackColor: AppColors.primaryColor.withValues(alpha: 0.35),
              activeColor: AppColors.primaryColor,
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => ctrl.requestHealthPermissions(),
                icon: Icon(Icons.health_and_safety_outlined, size: 18, color: accent),
                label: Text(
                  'Refresh health permissions',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: accent,
                  ),
                ),
              ),
            ),
            if (Platform.isAndroid && !ready)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => ctrl.openHealthConnectSettings(),
                  icon: Icon(Icons.open_in_new_rounded, size: 18, color: accent),
                  label: Text(
                    'Open Health Connect',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: accent,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}