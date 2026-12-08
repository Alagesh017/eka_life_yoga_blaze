import 'package:flutter/material.dart';

import '../../core/theme/app_button_theme.dart';

class EkaOutlinedButton extends StatelessWidget {
  const EkaOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isExpanded = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isExpanded;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 8),
        ],
        Text(label),
      ],
    );

    final button = OutlinedButton(
      onPressed: onPressed,
      style: AppButtonTheme.outlinedStyle(brightness),
      child: child,
    );

    if (isExpanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}