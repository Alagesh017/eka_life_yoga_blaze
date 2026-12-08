// lib/features/yoga/widgets/date_picker_field.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../helpers/activity_page_theme.dart';

class DatePickerField extends StatelessWidget {
  final String display;
  final VoidCallback onTap;
  final Color primaryColor;
  final bool loading;

  const DatePickerField({
    super.key,
    required this.display,
    required this.onTap,
    required this.primaryColor,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: "Date",
              labelStyle: TextStyle(
                color: ActivityPageTheme.mutedText(context),
              ),
              prefixIcon: Icon(
                Icons.calendar_today_outlined,
                color: ActivityPageTheme.mutedText(context),
              ),
              filled: true,
              fillColor: ActivityPageTheme.accentSurface(context),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: ActivityPageTheme.border(context),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: primaryColor, width: 1.5),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            child: Text(
              display,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ActivityPageTheme.headingText(context),
              ),
            ),
          ),
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}
