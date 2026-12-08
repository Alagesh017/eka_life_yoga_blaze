import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class StartButton extends StatelessWidget {
  final VoidCallback? onPressed; 
  final bool isEnabled;
  final String text;

  const StartButton({
    super.key,
    required this.onPressed,
    required this.isEnabled,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed, 
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all<Color>(
            isEnabled ? AppColors.green : AppColors.grey),
      ),
      child: Text(text),
    );
  }
}
