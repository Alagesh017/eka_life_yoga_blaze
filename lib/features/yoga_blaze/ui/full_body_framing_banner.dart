import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';

/// On-screen framing hint when skeleton overlay is hidden.
class FullBodyFramingBanner extends StatelessWidget {
  const FullBodyFramingBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    if (message.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 88),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.deepIndigo.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.tealCyan.withValues(alpha: 0.45)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.tealCyan,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}