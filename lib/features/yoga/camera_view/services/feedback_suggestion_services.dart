import 'dart:convert' show LineSplitter;
import 'package:get/get.dart';
import '../../../../app/core/api_end_points/uri_constants.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';
import '../../../../app/common/utils/text_encoding_utils.dart';
import '../models/feedback_suggestion_models.dart';

class FeedbackSuggestionsService extends GetxService {
  final APIClient _api;
  FeedbackSuggestionsService(this._api);

  Future<List<SuggestionChoice>> fetchSuggestionChoices(
      {bool includeDeleted = false}) async {
    const path = URIConstants.feedbackSuggestions;

    final dynamic res = await _api.get(
      RequestObject(
        uri: path,
        queryParameters:
            includeDeleted ? const {'include_deleted': '1'} : const {},
      ),
      protected: true,
    );

    List<Map<String, dynamic>> toItems(dynamic v) {
      if (v is List) {
        return v.whereType<Map<String, dynamic>>().toList(growable: false);
      }
      if (v is Map<String, dynamic>) {
        final inner = v['data'] ?? v['results'] ?? v['items'];
        if (inner is List) return toItems(inner);
        if (inner is Map<String, dynamic>) return <Map<String, dynamic>>[inner];
        return <Map<String, dynamic>>[v];
      }
      return const <Map<String, dynamic>>[];
    }

    String? extractLabel(String raw) {
      final lines = const LineSplitter().convert(raw);
      for (final line in lines) {
        final m = RegExp(r'^\s*Suggestion\s*:\s*(.+)$', caseSensitive: false)
            .firstMatch(line);
        if (m != null) return repairDisplayText(m.group(1)!.trim());
      }
      final trimmed = raw.trim();
      if (RegExp(r'^\s*Exercise\s*:', caseSensitive: false).hasMatch(trimmed)) {
        return null;
      }
      if (trimmed.isEmpty) return null;
      final text = repairDisplayText(trimmed);
      return text.length > 60 ? '${text.substring(0, 57)}...' : text;
    }

    final items = toItems(res);
    final seen = <String>{};
    final out = <SuggestionChoice>[];

    for (final m in items) {
      final del = (m['delete_status'] as bool?) ?? false;
      if (!includeDeleted && del) continue;

      final raw = (m['feedback'] ?? '').toString();
      final label = extractLabel(raw);
      if (label == null || label.isEmpty) continue;

      final key = label.toLowerCase();
      if (seen.contains(key)) continue;
      seen.add(key);

      out.add(SuggestionChoice(id: (m['id'] ?? 0) as int, label: label));
    }

    if (!out.any(
        (e) => e.label.toLowerCase() == 'other' || e.id == kOtherChoice.id)) {
      out.add(kOtherChoice);
    }

    out.sort((a, b) {
      final ai = a.id, bi = b.id;
      if (ai != bi) return ai.compareTo(bi);
      return a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });

    return out;
  }

  // Legacy single-text endpoint (optional)
  Future<void> createFeedbackSuggestion({required String feedback}) async {
    const path = URIConstants.feedbackSuggestions;
    await _api.post(
      RequestObject(uri: path, payload: {'feedback': feedback}),
      protected: true,
    );
  }
}
