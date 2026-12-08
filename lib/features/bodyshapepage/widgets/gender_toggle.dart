import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';
import '../controller/body_shape_controller.dart';

class GenderToggle extends GetView<BodyShapeController> {
  final String label;
  final int gender;
  final IconData icon;

  const GenderToggle({
    super.key,
    required this.label,
    required this.gender,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isSelected = controller.selectedGender.value == gender;
      final fg = isSelected
          ? ProfileFlowTheme.selectedSegmentForeground(context)
          : ProfileFlowTheme.unselectedSegmentForeground(context);
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            controller.changeGender(gender);
          },
          borderRadius: BorderRadius.circular(22),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}