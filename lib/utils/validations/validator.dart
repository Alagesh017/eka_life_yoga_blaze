// lib/utils/validators.dart

import 'dart:core';

typedef StrValidator = String? Function(String? v);

String? requiredValidator(String? v) {
  if (v == null || v.trim().isEmpty) return 'This field is required';
  return null;
}

String? nameValidator(String? v) {
  final value = (v ?? '').trim();
  if (value.isEmpty) return 'Routine name is required';
  if (value.length < 2 || value.length > 50) {
    return 'Name must be 2–50 characters';
  }
  final re = RegExp(r"""^[A-Za-z0-9 .,_\-@#&()\/+!*?:;'"\[\]{}|%~^]+$""");
  if (!re.hasMatch(value)) {
    return 'Only letters, numbers, spaces and basic punctuation are allowed';
  }
  return null;
}

String? emailValidator(String? v) {
  final value = (v ?? '').trim();
  if (value.isEmpty) return '* Email is required';
  final re = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
  if (!re.hasMatch(value)) return 'Please enter a valid email address';
  return null;
}

String? passwordValidator(String? v) {
  final value = v ?? '';
  if (value.isEmpty) return '* Password is required';
  final List<String> errors = [];
  if (value.length < 8) errors.add('8+ characters');
  if (!RegExp(r'[A-Z]').hasMatch(value)) errors.add('uppercase');
  if (!RegExp(r'[a-z]').hasMatch(value)) errors.add('lowercase');
  if (!RegExp(r'[0-9]').hasMatch(value)) errors.add('number');
  if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) errors.add('symbol');
  if (errors.isNotEmpty) return 'Needs: ${errors.join(', ')}';
  return null;
}

String? dateRangeValidator(DateTime? start, DateTime? end) {
  if (start == null || end == null) return 'Select both start and end dates';
  if (end.isBefore(start)) return 'End date must be after start date';

  // Calculate difference in days
  final difference = end.difference(start).inDays;
  if (difference < 7) {
    return 'Date range must be at least 7 days (1 week)';
  }

  return null;
}

String? daysSelectedValidator(Set<int> ids) {
  if (ids.isEmpty) return 'Select at least one day';
  return null;
}

// UI hint only
String passwordStrengthLabel(String v) {
  int score = 0;
  if (v.length >= 8) score++;
  if (RegExp(r'[A-Z]').hasMatch(v)) score++;
  if (RegExp(r'[a-z]').hasMatch(v)) score++;
  if (RegExp(r'[0-9]').hasMatch(v)) score++;
  if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(v)) score++;
  if (score <= 2) return 'Weak';
  if (score <= 4) return 'Medium';
  return 'Strong';
}

String? phoneValidator(String? v) {
  if (v == null || v.trim().isEmpty) return null; // optional
  final t = v.trim();
  final digits = t.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return 'Enter a valid phone number';
  if (digits.length != 10) {
    return 'Phone number must be exactly 10 digits';
  }
  return null;
}

String? usernameValidator(String? v) {
  final value = (v ?? '').trim();
  if (value.isEmpty) return 'Username is required';
  if (value.length < 2 || value.length > 30) {
    return 'Username must be 2–30 characters';
  }
  // Only allow letters, numbers, spaces, and underscores
  // No special characters or symbols
  final re = RegExp(r'^[A-Za-z0-9_ ]+$');
  if (!re.hasMatch(value)) {
    return 'Only letters, numbers, spaces and underscores allowed. No special characters or symbols';
  }
  return null;
}

String? personNameValidator(String? v) {
  final value = (v ?? '').trim();
  if (value.isEmpty) return 'Name is required';
  if (value.length < 2 || value.length > 50) {
    return 'Name must be 2–50 characters';
  }
  // Only allow letters and spaces - no numbers or special characters
  final re = RegExp(r'^[A-Za-z ]+$');
  if (!re.hasMatch(value)) {
    return 'Only letters and spaces allowed. No numbers or special characters';
  }
  return null;
}
