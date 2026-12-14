import 'package:intl/intl.dart';

abstract final class HomeLeaderboardDisplayHelper {
  static final _stepsFmt = NumberFormat.decimalPattern();

  static String shortName(String? raw, {String fallback = 'User'}) {
    final n = raw?.trim() ?? '';
    if (n.isEmpty) return fallback;
    if (n.contains('@')) {
      final local = n.split('@').first;
      return local.isEmpty ? fallback : local;
    }
    return n;
  }

  static String yogaValueLabel(Map<String, dynamic> row) {
    final hold = (row['holdTime'] as num?)?.toInt() ?? 0;
    if (hold > 0) {
      final hours = hold / 3600.0;
      if (hours >= 1) {
        return '${hours.toStringAsFixed(1)} hrs';
      }
      final mins = (hold / 60).round().clamp(1, 24 * 60);
      return '$mins min';
    }
    final kcal = ((row['calories'] as num?) ?? 0).round();
    return '$kcal kcal';
  }

  static String stepsValueLabel(Map<String, dynamic> row) {
    final steps = ((row['steps'] as num?) ?? 0).round();
    return _stepsFmt.format(steps);
  }
}