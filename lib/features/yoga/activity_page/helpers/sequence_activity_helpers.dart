/// Shared parsing for sequence yoga rows in activity lists.
class SequenceActivityHelpers {
  static const String _yogaImageBase =
      'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

  static bool isSequenceSession(Map<String, dynamic> activity) {
    if (activity['session_started'] == true) return false;
    return stepAccuracies(activity).isNotEmpty;
  }

  static int totalSteps(Map<String, dynamic> activity) {
    final t = activity['total_steps'] ?? activity['totalSteps'];
    if (t is num && t.toInt() > 0) return t.toInt();
    final names = stepNames(activity);
    if (names.isNotEmpty) return names.length;
    final acc = stepAccuracies(activity);
    return acc.length;
  }

  static List<Map<String, dynamic>> stepAccuracies(
      Map<String, dynamic> activity) {
    final raw = activity['step_accuracies'] ?? activity['stepAccuracies'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Map<int, int> accuracyByStepNumber(Map<String, dynamic> activity) {
    final map = <int, int>{};
    for (final row in stepAccuracies(activity)) {
      final n = row['step_number'] ?? row['stepNumber'];
      final acc = row['accuracy'];
      int? stepNum;
      if (n is num) {
        stepNum = n.toInt();
      } else if (n is String) {
        stepNum = int.tryParse(n);
      }
      if (stepNum == null || stepNum <= 0) continue;
      if (acc is num) {
        map[stepNum] = acc.round().clamp(0, 100);
      }
    }
    return map;
  }

  static List<String> stepNames(Map<String, dynamic> activity) {
    final raw = activity['step_names'] ?? activity['stepNames'];
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    final fromAcc = <String>[];
    for (final row in stepAccuracies(activity)) {
      final t = (row['title'] ?? '').toString().trim();
      if (t.isNotEmpty) fromAcc.add(t);
    }
    if (fromAcc.isNotEmpty) return fromAcc;
    return const [];
  }

  static Set<int> completedStepNumbers(Map<String, dynamic> activity) {
    return accuracyByStepNumber(activity).keys.toSet();
  }

  static int completedStepCount(Map<String, dynamic> activity) {
    return completedStepNumbers(activity).length;
  }

  static String? coverImageUrl(Map<String, dynamic> activity) {
    final raw = activity['cover_image'] ??
        activity['coverImage'] ??
        activity['imagePath'] ??
        activity['image_path'];
    if (raw == null) return null;
    final path = raw.toString().trim();
    if (path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$_yogaImageBase${path.replaceFirst(RegExp(r'^/+'), '')}';
  }
}
