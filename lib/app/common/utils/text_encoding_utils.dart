import 'dart:convert';

/// Repairs strings where UTF-8 bytes were misread as Latin-1 (e.g. ðŸŒŸ → 🌟).
String repairDisplayText(String? input) {
  if (input == null || input.isEmpty) return input ?? '';

  final hasMojibake = input.contains('Ã') ||
      input.contains('ðŸ') ||
      input.contains('â€') ||
      input.contains('â†');

  if (!hasMojibake) return input;

  try {
    final repaired = utf8.decode(latin1.encode(input), allowMalformed: true);
    if (repaired.isNotEmpty && repaired != input) {
      return repaired;
    }
  } catch (_) {}

  return input;
}

/// Applies [repairDisplayText] to every string in a list (e.g. API quotes).
List<String> repairDisplayTextList(List<String> items) {
  return items.map(repairDisplayText).toList();
}