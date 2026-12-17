import '../../home_screen/model/yoga_routine.dart';

/// Maps AI suggestion payloads to [YogaRoutine] for choose-routine UI.
abstract final class AskAiSuggestionMapper {
  static int? _routineId(Map<String, dynamic> item) {
    final raw = item['routine_id'] ?? item['routine_yoga_id'] ?? item['id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  static bool hasDisplayableMetadata(Map<String, dynamic>? routineJson) {
    if (routineJson == null) return false;
    final meta = routineJson['yoga_metadata'];
    return meta is Map && meta.isNotEmpty;
  }

  static Map<String, dynamic> _coerceIds(Map<String, dynamic> json, int id) {
    final out = Map<String, dynamic>.from(json);
    final raw = out['routine_yoga_id'] ?? out['id'];
    if (raw is num) {
      out['routine_yoga_id'] = raw.toInt();
    } else {
      out['routine_yoga_id'] = id;
    }
    out['id'] = out['routine_yoga_id'];
    return out;
  }

  static void _overlaySuggestionFields(
    Map<String, dynamic> out,
    Map<String, dynamic> item,
    int id,
  ) {
    out['routine_yoga_id'] = id;
    final name =
        item['routine_name'] ?? item['routine_yoga_name'] ?? out['routine_yoga_name'];
    if (name != null && '$name'.trim().isNotEmpty) {
      out['routine_yoga_name'] = name;
    }
    for (final key in [
      'difficulty_level',
      'description',
      'image_path',
      'image_url',
      'activity_type',
      'days_list',
      'daysList',
    ]) {
      final v = item[key];
      if (v != null && (out[key] == null || out[key] == '')) {
        out[key] = v;
      }
    }
  }

  /// Same shape as [YogaRoutine.fromJson] on list payloads from choose routine.
  static YogaRoutine? toYogaRoutine(
    Map<String, dynamic> item, {
    Map<String, dynamic>? routineJson,
  }) {
    final id = _routineId(item);
    if (id == null || id <= 0) return null;

    if (routineJson != null && hasDisplayableMetadata(routineJson)) {
      final out = _coerceIds(routineJson, id);
      _overlaySuggestionFields(out, item, id);
      return YogaRoutine.fromJson(out);
    }
    return null;
  }
}