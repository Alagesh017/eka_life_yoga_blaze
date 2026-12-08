import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';
import '../controller/body_shape_controller.dart';

/// Hint + selected shape label — pinned above the Next button.
class BodyShapeSelectionFooter extends GetView<BodyShapeController> {
  const BodyShapeSelectionFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Obx(
        () => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                controller.selectedShape.value ?? '',
                key: ValueKey<String>(controller.selectedShape.value ?? ''),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: ProfileFlowTheme.headingText(context),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Swipe to explore body types',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: ProfileFlowTheme.subtleText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}