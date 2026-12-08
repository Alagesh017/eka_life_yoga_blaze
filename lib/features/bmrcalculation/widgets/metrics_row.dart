import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';
import '../controller/bmrcontroller.dart';

/// Height · weight · gender · age in one horizontal row.
class MetricsRow extends StatelessWidget {
  const MetricsRow({
    super.key,
    required this.heightValue,
    required this.weightValue,
    required this.selectedGender,
  });

  final double heightValue;
  final double weightValue;
  final int selectedGender;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BMRController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your metrics',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ProfileFlowTheme.headingText(context),
          ),
        ),
        const SizedBox(height: 10),
        Obx(() {
          final age = controller.selectedAge.value;
          return Row(
            children: [
              Expanded(
                child: _MetricCell(
                  label: 'Height',
                  value: '${heightValue.toStringAsFixed(0)} cm',
                ),
              ),
              _divider(context),
              Expanded(
                child: _MetricCell(
                  label: 'Weight',
                  value: '${weightValue.toStringAsFixed(0)} kg',
                ),
              ),
              _divider(context),
              Expanded(
                child: _MetricCell(
                  label: 'Gender',
                  value: selectedGender == 1 ? 'Male' : 'Female',
                ),
              ),
              _divider(context),
              Expanded(
                child: _MetricCell(
                  label: 'Age',
                  value: age > 0 ? '$age yrs' : '—',
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _divider(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      color: ProfileFlowTheme.border(context),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: ProfileFlowTheme.mutedText(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ProfileFlowTheme.headingText(context),
            ),
          ),
        ],
      ),
    );
  }
}