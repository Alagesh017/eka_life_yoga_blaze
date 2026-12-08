import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/profile_flow_theme.dart';
import '../controller/body_shape_controller.dart';
import 'gender_toggle.dart';

class GenderToggleRow extends GetView<BodyShapeController> {
  const GenderToggleRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isFemale = controller.selectedGender.value == 0;
      final fill = ProfileFlowTheme.selectedSegmentFill(context);
      return Container(
        height: 52,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: ProfileFlowTheme.cardSurface(context),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: ProfileFlowTheme.border(context)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final halfW = constraints.maxWidth / 2;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: isFemale ? 0 : halfW,
                  top: 0,
                  bottom: 0,
                  width: halfW,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: fill,
                      boxShadow: [
                        BoxShadow(
                          color: ProfileFlowTheme.cardShadow(context),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                const Row(
                  children: [
                    Expanded(
                      child: GenderToggle(
                        label: 'Female',
                        gender: 0,
                        icon: Icons.female_rounded,
                      ),
                    ),
                    Expanded(
                      child: GenderToggle(
                        label: 'Male',
                        gender: 1,
                        icon: Icons.male_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    });
  }
}