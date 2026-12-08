/// Formats meditation durations using seconds (not floored to whole minutes).
class MeditationDurationFormat {
  MeditationDurationFormat._();

  /// e.g. `45s`, `5m 30s`, `1h 5m`
  static String display(int seconds) {
    if (seconds <= 0) return '0s';
    if (seconds < 60) return '${seconds}s';

    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    if (hours > 0) {
      if (minutes > 0 && secs > 0) return '${hours}h ${minutes}m ${secs}s';
      if (minutes > 0) return '${hours}h ${minutes}m';
      if (secs > 0) return '${hours}h ${secs}s';
      return '${hours}h';
    }

    if (secs > 0) return '${minutes}m ${secs}s';
    return '${minutes}m';
  }

  /// Compact label for activity rings: `5m 12s/20m`
  static String ringValue(int seconds, int goalMinutes) {
    final goalLabel = '${goalMinutes}m';
    if (seconds <= 0) return '0s/$goalLabel';
    return '${display(seconds)}/$goalLabel';
  }

  static double progress(int seconds, int goalMinutes) {
    if (goalMinutes <= 0) return 0;
    final goalSec = goalMinutes * 60;
    if (goalSec <= 0) return 0;
    return (seconds / goalSec).clamp(0.0, 1.0);
  }
}
