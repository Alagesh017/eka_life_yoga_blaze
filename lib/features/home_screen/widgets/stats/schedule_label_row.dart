import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';

class ScheduleLabelRow extends StatelessWidget {
  final List<int> selectedIsoDays;

  const ScheduleLabelRow({
    super.key,
    required this.selectedIsoDays,
  });

  String _weekdayShort(int iso) {
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return names[iso] ?? '$iso';
  }

  @override
  Widget build(BuildContext context) {
    if (selectedIsoDays.isEmpty) {
      return const SizedBox.shrink();
    }

    final labels = <String>[];
    for (var i = 0; i < selectedIsoDays.length; i++) {
      labels.add('Day ${i + 1} – ${_weekdayShort(selectedIsoDays[i])}');
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Text(
        labels.join('  |  '),
        style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.black60),
        textAlign: TextAlign.center,
      ),
    );
  }
}
