import 'package:flutter/material.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../utils/validations/validator.dart';

class DateRangeErrorField extends StatelessWidget {
  const DateRangeErrorField({
    super.key,
    required this.startDate,
    required this.endDate,
    this.showHelper = false,
    this.shouldValidate = false,
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final bool showHelper;
  final bool shouldValidate;

  @override
  Widget build(BuildContext context) {
    if (!shouldValidate) {
      if (showHelper) {
        return const Padding(
          padding: EdgeInsets.only(left: 12, top: 6),
          child: Text(
            'Choose both dates; end must be after start.',
            style: TextStyle(color: AppColors.grey),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    return FormField<void>(
      autovalidateMode: AutovalidateMode.always,
      validator: (_) => dateRangeValidator(startDate, endDate),
      builder: (state) {
        if (state.hasError) {
          return Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              state.errorText!,
              style: const TextStyle(color: AppColors.red),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
