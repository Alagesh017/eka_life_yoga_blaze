import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../helpers/custom_routine_theme.dart';

/// Dialog for adding more days to the routine
class AddDaysDialog extends StatelessWidget {
  final List<SelectDaysEntity> availableDays;
  final Function(List<SelectDaysEntity>) onDaysSelected;
  final RxList<SelectDaysEntity> selectedNewDays = <SelectDaysEntity>[].obs;

  AddDaysDialog({
    super.key,
    required this.availableDays,
    required this.onDaysSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AlertDialog(
        title: Text(
          'Add More Days',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: availableDays.map((day) {
              final isSelected = selectedNewDays.contains(day);
              return CheckboxListTile(
                value: isSelected,
                onChanged: (checked) {
                  if (checked == true) {
                    selectedNewDays.add(day);
                  } else {
                    selectedNewDays.remove(day);
                  }
                },
                title: Text(
                  day.dayName,
                  style: GoogleFonts.poppins(),
                ),
                activeColor: CustomRoutineTheme.primaryTeal(context),
                contentPadding: EdgeInsets.zero,
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel', style: GoogleFonts.poppins()),
          ),
          FilledButton(
            onPressed: selectedNewDays.isEmpty
                ? null
                : () {
                    Navigator.of(context).pop();
                    onDaysSelected(selectedNewDays);
                  },
            style: FilledButton.styleFrom(
              backgroundColor: CustomRoutineTheme.primaryTeal(context),
            ),
            child: Text(
              'Add ${selectedNewDays.length} ${selectedNewDays.length == 1 ? 'Day' : 'Days'}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
