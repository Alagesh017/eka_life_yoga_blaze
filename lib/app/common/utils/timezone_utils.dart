/// Timezone utilities used across the entire app.
///
/// Returns the device's UTC offset as a string like "+05:30" or "-05:00".
/// This is sent to the backend as the `timezone` field in POST payloads
/// and as the `?tz=` query parameter in GET requests.
class TimezoneUtils {
  /// Returns the device's UTC offset string, e.g. "+05:30", "-05:00", "+00:00".
  static String deviceTz() {
    final offset = DateTime.now().timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final h = offset.inHours.abs().toString().padLeft(2, '0');
    final m = offset.inMinutes.remainder(60).abs().toString().padLeft(2, '0');
    return '$sign$h:$m';
  }

  /// Returns today's local date as "YYYY-MM-DD".
  static String localDateString([DateTime? dt]) {
    final now = dt ?? DateTime.now();
    return '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  /// Device local wall-clock time for yoga session storage (YYYY-MM-DD HH:MM:SS).
  static String localTimestampString([DateTime? dt]) {
    final now = dt ?? DateTime.now();
    return '${localDateString(now)} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';
  }

  /// Parse API/session timestamps as device-local wall clock (no UTC shift).
  static DateTime? parseLocalTimestamp(dynamic raw) {
    if (raw == null) return null;
    var text = raw.toString().trim();
    if (text.isEmpty) return null;
    text = text.replaceFirst('T', ' ').replaceAll('Z', '').trim();
    if (text.contains('.')) {
      text = text.split('.').first;
    }

    final space = text.indexOf(' ');
    if (space <= 0) {
      return DateTime.tryParse(text);
    }

    final dateParts = text.substring(0, space).split('-');
    final timeParts = text.substring(space + 1).split(':');
    if (dateParts.length != 3) {
      return DateTime.tryParse(text);
    }

    final year = int.tryParse(dateParts[0]);
    final month = int.tryParse(dateParts[1]);
    final day = int.tryParse(dateParts[2]);
    if (year == null || month == null || day == null) {
      return DateTime.tryParse(text);
    }

    final hour = int.tryParse(timeParts.isNotEmpty ? timeParts[0] : '0') ?? 0;
    final minute =
        int.tryParse(timeParts.length > 1 ? timeParts[1] : '0') ?? 0;
    final second =
        int.tryParse(timeParts.length > 2 ? timeParts[2] : '0') ?? 0;

    return DateTime(year, month, day, hour, minute, second);
  }

  static bool _activityTimestampIsUtcLegacy(Map<String, dynamic> activity) {
    if (activity['timestamp_utc'] == true || activity['timestamp_utc'] == 1) {
      return true;
    }
    final flag = activity['timestamp_is_local'];
    if (flag == false || flag == 0) return true;
    if (flag is String && flag.toLowerCase() == 'false') return true;
    return false;
  }

  static bool _activityTimestampIsLocal(Map<String, dynamic> activity) {
    if (_activityTimestampIsUtcLegacy(activity)) return false;
    final flag = activity['timestamp_is_local'];
    if (flag == true || flag == 1) return true;
    if (flag is String && flag.toLowerCase() == 'true') return true;
    if (activity['client_local_time'] != null) return true;
    if (activity['device_timezone'] != null) return true;
    // Naive "YYYY-MM-DD HH:MM:SS" from yoga_activity JSON is device wall clock.
    final raw = activity['timestamp'] ?? activity['completed_at'];
    if (raw != null && _isNaiveWallClockString(raw.toString())) return true;
    return false;
  }

  static bool _isNaiveWallClockString(String text) {
    final t = text.trim().replaceFirst('T', ' ').split('.').first;
    if (t.length < 19) return false;
    if (t.endsWith('Z')) return false;
    if (t.contains('+') || t.contains('-', 11)) return false;
    return RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$').hasMatch(t);
  }

  /// Yoga activity timestamps: device wall clock by default (no +offset on display).
  static DateTime? parseActivityTimestamp(Map<String, dynamic> activity) {
    final raw = activity['timestamp'] ??
        activity['client_local_time'] ??
        activity['completed_at'];
    if (raw == null) return null;

    final wall = parseLocalTimestamp(raw);
    if (wall == null) return null;

    if (_activityTimestampIsLocal(activity)) {
      return wall;
    }

    // Rare legacy rows: UTC components stored without timezone marker.
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).toLocal();
  }
}
