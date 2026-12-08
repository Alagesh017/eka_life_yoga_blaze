import 'package:flutter/services.dart';

final List<TextInputFormatter> nameInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z ]')),
  TextInputFormatter.withFunction((oldValue, newValue) {
    final raw = newValue.text;
    final fixed = raw
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .replaceFirst(RegExp(r'^\s+'), '');
    final capped = fixed.length > 50 ? fixed.substring(0, 50) : fixed;
    return TextEditingValue(
      text: capped,
      selection: TextSelection.collapsed(offset: capped.length),
      composing: TextRange.empty,
    );
  }),
];
