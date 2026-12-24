import 'package:flutter/material.dart';

import '../../../app/core/config/globals.dart';
import '../../../styles/themes/app_colors.dart';

const String kYogaSkipWarningHiddenPref = 'yoga_camera_skip_warning_dont_show';

/// Legacy [CameraView._showSkipPoseWarningDialog] parity.
Future<bool> showYogaSkipPoseWarningDialog(BuildContext context) async {
  final hidden =
      Globals.sharedPreferences.getBool(kYogaSkipWarningHiddenPref) ?? false;
  if (hidden) return true;

  var dontShowAgain = false;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Skip this pose?',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your progress for this pose may be saved as incomplete. '
                  'You will move to the next pose in your routine.',
                  style: TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: dontShowAgain,
                  onChanged: (v) {
                    setDialogState(() => dontShowAgain = v ?? false);
                  },
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    "Don't show this again",
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Stay'),
              ),
              FilledButton(
                onPressed: () async {
                  if (dontShowAgain) {
                    await Globals.sharedPreferences.setBool(
                      kYogaSkipWarningHiddenPref,
                      true,
                    );
                  }
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryButtonColor,
                ),
                child: const Text('Skip pose'),
              ),
            ],
          );
        },
      );
    },
  );

  return result == true;
}
