// ignore_for_file: library_private_types_in_public_api

import 'package:flutter/material.dart';

import '../../../../../styles/themes/app_colors.dart';
import 'animated_check_core.dart';

class SuccessTick extends StatelessWidget {
  const SuccessTick({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(seconds: 1),
      curve: Curves.easeInOutCirc,
      builder: (context, v, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(width: 3, color: AppColors.green)),
                child: AnimatedCheck(
                  progress: AlwaysStoppedAnimation<double>(v),
                  size: 100,
                  color: AppColors.green,
                )),
          ],
        ),
      ),
    );
  }
}
