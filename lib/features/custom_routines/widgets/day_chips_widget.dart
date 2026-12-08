import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Widget to build day chips for displaying day changes
class DayChipsWidget extends StatelessWidget {
  final List<int> dayIds;
  final String label;
  final Color color;

  const DayChipsWidget({
    super.key,
    required this.dayIds,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final dayNames = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 11,
            color: color.withValues(alpha: 0.7),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: dayIds.map((id) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Text(
                id > 0 && id < 8 ? dayNames[id] : '?',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
