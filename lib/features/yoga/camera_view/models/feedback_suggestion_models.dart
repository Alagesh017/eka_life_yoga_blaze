import 'dart:convert';

import '../../../../app/common/utils/text_encoding_utils.dart';

class SuggestionChoice {
  final int id;
  final String label;

  const SuggestionChoice({required this.id, required this.label});

  // Extract a clean label from a backend feedback string.
  // - Prefer the "Suggestion: ..." line.
  // - If no "Suggestion:" exists but the text starts with "Exercise:", skip (return null).
  // - Otherwise use the trimmed single-line text (shortened for chips).
  static String? _extractLabel(String raw) {
    final lines = const LineSplitter().convert(raw); // handles \n, \r\n, etc.
    for (final line in lines) {
      final m = RegExp(r'^\s*Suggestion\s*:\s*(.+)$', caseSensitive: false).firstMatch(line);
      if (m != null) return repairDisplayText(m.group(1)!.trim());
    }
    final trimmed = raw.trim();
    if (RegExp(r'^\s*Exercise\s*:', caseSensitive: false).hasMatch(trimmed)) return null;
    if (trimmed.isEmpty) return null;
    final text = repairDisplayText(trimmed);
    return text.length > 60 ? '${text.substring(0, 57)}...' : text;
  }

  factory SuggestionChoice.fromJson(Map<String, dynamic> json) {
    final raw = (json['feedback'] ?? '').toString();
    final clean = _extractLabel(raw);
    // If clean is null here, caller should skip this record.
    return SuggestionChoice(
      id: (json['id'] ?? 0) as int,
      label: clean ?? '', // will be filtered out by service if empty
    );
  }
}

// App-side sentinel
const SuggestionChoice kOtherChoice = SuggestionChoice(id: -1, label: 'Other');