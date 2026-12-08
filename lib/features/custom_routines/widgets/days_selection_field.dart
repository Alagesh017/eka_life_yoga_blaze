// ignore_for_file: unnecessary_to_list_in_spreads

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../utils/validations/validator.dart';
import '../helpers/custom_routine_theme.dart';
import '../../select_dates_page/modal/select_days_entity.dart';

class DaysSelectionField extends StatelessWidget {
  const DaysSelectionField({
    super.key,
    required this.daysFuture,
    required this.daysOpen,
    required this.selectedDayIds,
    required this.onToggleOpen,
    required this.onSelectAll,
    required this.onClear,
    required this.onToggleDay,
    this.initiallyOpen = true,
    this.shouldValidate = true, 
  });

  final Future<List<SelectDaysEntity>> daysFuture;
  final bool daysOpen;
  final Set<int> selectedDayIds;
  final VoidCallback onToggleOpen;
  final void Function(List<SelectDaysEntity> days) onSelectAll;
  final VoidCallback onClear;
  final void Function(int id, bool checked) onToggleDay;
  final bool initiallyOpen;
  final bool shouldValidate; 

  String _abbr(String name) => name.length <= 3 ? name : name.substring(0, 3);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SelectDaysEntity>>(
      future: daysFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CustomRoutineTheme.cardSurface(context),
              border: Border.all(color: CustomRoutineTheme.border(context)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: CustomRoutineTheme.primaryTeal(context),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Loading days...',
                  style: GoogleFonts.poppins(
                    color: CustomRoutineTheme.bodyText(context),
                  ),
                ),
              ],
            ),
          );
        }
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CustomRoutineTheme.cardSurface(context),
              border: Border.all(color: AppColors.red300),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Failed to load days. Please try again.',
              style: GoogleFonts.poppins(color: AppColors.red),
            ),
          );
        }

        final days = snapshot.data ?? const <SelectDaysEntity>[];

        return FormField<Set<int>>(
          autovalidateMode: shouldValidate
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          initialValue: Set<int>.from(selectedDayIds),
          validator: (_) => daysSelectedValidator(selectedDayIds),
          builder: (state) {
            final open = daysOpen || initiallyOpen;

            return Container(
              decoration: BoxDecoration(
                color: CustomRoutineTheme.cardSurface(context),
                border: Border.all(color: CustomRoutineTheme.border(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    dense: true,
                    title: Text(
                      'Days Selection',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: CustomRoutineTheme.headingText(context),
                      ),
                    ),
                    subtitle: Text(
                      selectedDayIds.isEmpty
                          ? 'Select Days'
                          : days
                              .where((d) => selectedDayIds.contains(d.id))
                              .map((d) => _abbr(d.dayName))
                              .join(', '),
                      style: GoogleFonts.poppins(
                        color: selectedDayIds.isEmpty
                            ? CustomRoutineTheme.subtleText(context)
                            : CustomRoutineTheme.bodyText(context),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.blue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${selectedDayIds.length} Days',
                            style: GoogleFonts.poppins(
                              color: AppColors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          open ? Icons.expand_less : Icons.expand_more,
                          color: CustomRoutineTheme.mutedText(context),
                        ),
                      ],
                    ),
                    onTap: onToggleOpen,
                  ),
                  if (open)
                    Divider(
                      height: 1,
                      color: CustomRoutineTheme.divider(context),
                    ),
                  if (open)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            child: Row(
                              children: [
                                TextButton(
                                  onPressed: () {
                                    onSelectAll(days);
                                    state.didChange(selectedDayIds);
                                  },
                                  child: Text('Select All',
                                      style: GoogleFonts.poppins()),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () {
                                    onClear(); 
                                    state.didChange(selectedDayIds);
                                  },
                                  child: Text('Clear',
                                      style: GoogleFonts.poppins(
                                          color: AppColors.red)),
                                ),
                              ],
                            ),
                          ),
                          ...days.map((d) {
                            final checked = selectedDayIds.contains(d.id);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              title: Text(
                                d.dayName,
                                style: GoogleFonts.poppins(
                                  color: CustomRoutineTheme.bodyText(context),
                                ),
                              ),
                              value: checked,
                              onChanged: (v) {
                                onToggleDay(d.id, v == true);
                                state.didChange(selectedDayIds);
                              },
                              controlAffinity: ListTileControlAffinity.trailing,
                            );
                          }).toList(),
                          if (state.hasError && shouldValidate)
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 12, top: 6, bottom: 8),
                              child: Text(
                                state.errorText!,
                                style: const TextStyle(color: AppColors.red),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
