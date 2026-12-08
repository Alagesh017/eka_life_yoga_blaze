import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/profile_flow_theme.dart';
import '../controller/body_shape_controller.dart';

class BodyShapePageDots extends GetView<BodyShapeController> {
  const BodyShapePageDots({super.key});

  @override
  Widget build(BuildContext context) {
    final activeColor = ProfileFlowTheme.selectedSegmentFill(context);
    final inactiveColor = ProfileFlowTheme.unselectedSegmentForeground(context);
    return Obx(() {
      final count = controller.bodyShapes.length;
      final index = controller.carouselPageIndex.value;
      return Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (i) {
            final active = i == index;
            return GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                controller.jumpToShapeIndex(i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                margin: EdgeInsets.only(right: i < count - 1 ? 8 : 0),
                height: 6,
                width: active ? 28 : 10,
                decoration: BoxDecoration(
                  color: active ? activeColor : inactiveColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            );
          }),
        ),
      );
    });
  }
}