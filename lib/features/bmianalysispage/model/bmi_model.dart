import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class BMIModel {
  final double height; // cm
  final double weight; // kg
  final int gender;    // 0: female, 1: male (reserved for future adjustments)

  BMIModel({required this.height, required this.weight, required this.gender});

  double calculateBMI() {
    final hM = height / 100;
    return weight / (hM * hM);
  }

  String getBMICategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 24.9) return 'Normal weight';
    if (bmi < 29.9) return 'Overweight';
    return 'Obesity';
  }

  Color getCategoryColor(double bmi) {
    if (bmi < 18.5) return AppColors.green;
    if (bmi < 24.9) return AppColors.yellow;
    if (bmi < 29.9) return AppColors.orange;
    return AppColors.red;
  }
}
