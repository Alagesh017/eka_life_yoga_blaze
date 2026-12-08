// ignore_for_file: unnecessary_import
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/avatar_controller.dart';

class WeightPicker extends GetView<AvatarController> {
  const WeightPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final List<int> weights = List.generate(121, (index) => 30 + index);
    final initialIndex =
        ((controller.weightValue.value - 30).clamp(0, 120)).toInt();

    return Flexible(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              'Weight (Kg)',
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
                  controller.updateWeight(weights[index].toDouble()),
              children: weights
                  .map((w) => Text('$w',
                      style: GoogleFonts.poppins(
                          color: ProfileFlowTheme.bodyText(context),
                          fontSize: 15)))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
