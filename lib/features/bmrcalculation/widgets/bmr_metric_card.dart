import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/profile_flow_theme.dart';

class BMRMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;

  const BMRMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 650;

    return Container(
      padding: EdgeInsets.all(isVerySmallScreen
          ? 10
          : isSmallScreen
              ? 11
              : 12),
      decoration: BoxDecoration(
        color: ProfileFlowTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(isSmallScreen ? 12 : 14),
        border: Border.all(
            color: color.withValues(alpha: 0.2),
            width: isSmallScreen ? 1.5 : 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(isVerySmallScreen
                ? 3
                : isSmallScreen
                    ? 4
                    : 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(isSmallScreen ? 6 : 7),
            ),
            child: Icon(icon,
                color: color,
                size: isVerySmallScreen
                    ? 14
                    : isSmallScreen
                        ? 16
                        : 18),
          ),
          SizedBox(
              height: isVerySmallScreen
                  ? 3
                  : isSmallScreen
                      ? 4
                      : 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: isVerySmallScreen
                      ? 8
                      : isSmallScreen
                          ? 9
                          : 10,
                  color: ProfileFlowTheme.mutedText(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: isVerySmallScreen
                            ? 14
                            : isSmallScreen
                                ? 15
                                : 16,
                        color: color,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                  if (unit.isNotEmpty) ...[
                    const SizedBox(width: 2),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: Text(
                        unit,
                        style: GoogleFonts.poppins(
                          fontSize: isVerySmallScreen
                              ? 8
                              : isSmallScreen
                                  ? 9
                                  : 10,
                          color: ProfileFlowTheme.mutedText(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
