// ignore_for_file: unnecessary_import
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/avatar_controller.dart';

class HeightPicker extends GetView<AvatarController> {
  const HeightPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final List<int> heights = List.generate(101, (index) => 100 + index);
    final initialIndex =
        ((controller.heightValue.value - 100).clamp(0, 100)).toInt();

    return Flexible(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              'Height (cm)',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: ProfileFlowTheme.headingText(context),
              ),
            ),
          ),
          Expanded(
            child: CupertinoPicker(
              itemExtent: 32.0,
              scrollController:
                  FixedExtentScrollController(initialItem: initialIndex),
              onSelectedItemChanged: (index) =>
                  controller.updateHeight(heights[index].toDouble()),
              children: heights
                  .map((h) => Text('$h',
                      style: GoogleFonts.poppins(
                          color: ProfileFlowTheme.headingText(context), fontSize: 15)))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
