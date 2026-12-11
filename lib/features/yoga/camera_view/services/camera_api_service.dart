import 'package:get/get.dart';

import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';

class CameraApiService extends GetxService {
  APIClient? _api;

  CameraApiService([this._api]);

  Future<CameraApiService> init() async {
    _api ??= Get.find<APIClient>();
    return this;
  }

  Future<Map<String, dynamic>> postReview(
    String path,
    Map<String, dynamic> payload, {
    bool protected = true,
  }) async {
    final req = RequestObject(uri: path, payload: payload);
    final res = await _api!.post(req, protected: protected);
    return res;
  }

  Future<bool> postYogaData(
    String path,
    Map<String, dynamic> payload, {
    bool protected = true,
  }) async {
    final req = RequestObject(uri: path, payload: payload);
    try {
      final res = await _api!.post(req, protected: protected);
      if (res.containsKey('error')) return false;
      return res.containsKey('message') || res.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Fetch yoga details by yoga ID
  /// Returns a map with imagePath, metValue, title and other yoga details
  Future<Map<String, dynamic>?> getYogaById(
    int yogaId, {
    bool protected = false,
  }) async {
    final path = '/yoga_main/$yogaId';
    try {
      final req = RequestObject(uri: path);
      final res = await _api!.get(req, protected: protected);
      if (res.isNotEmpty && res['data'] != null) {
        return res['data'] as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Fetch yoga details by yoga name
  /// Returns a map with yogaId, metValue, and other yoga details
  Future<Map<String, dynamic>?> getYogaDetailsByName(
    String yogaName, {
    bool protected = false,
  }) async {
    final path = '/yoga_main/title/${Uri.encodeComponent(yogaName)}';
    try {
      final req = RequestObject(uri: path);
      final res = await _api!.get(req, protected: protected);

      if (res.isNotEmpty && res['data'] != null) {
        return res['data'] as Map<String, dynamic>;
      }
    } catch (e) {
      // Fall through to catalog matching. Some routine names are short display
      // names while /yoga_main/title expects the exact stored catalog title.
    }

    try {
      const req = RequestObject(uri: '/yoga_main');
      final res = await _api!.get(req, protected: protected);
      final data = res['data'];
      if (data is List) {
        return _findYogaInCatalog(
          List<Map<String, dynamic>>.from(data),
          yogaName,
        );
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Map<String, dynamic>? _findYogaInCatalog(
    List<Map<String, dynamic>> catalog,
    String yogaName,
  ) {
    final targetKey = _yogaSearchKey(yogaName);
    if (targetKey.isEmpty) return null;

    for (final item in catalog) {
      final title = item['title'] ??
          item['yoga_name'] ??
          item['name'] ??
          item['yogaName'] ??
          '';
      final titleKey = _yogaSearchKey(title.toString());
      if (titleKey == targetKey ||
          titleKey.startsWith(targetKey) ||
          targetKey.startsWith(titleKey)) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  String _yogaSearchKey(String value) {
    return value
        .toLowerCase()
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll('anjeneyasana', 'anjaneyasana')
        .replaceAll('anjene', 'anjane')
        .replaceAll('dhanuradana', 'dhanurasana')
        .replaceAll('dhanuraadana', 'dhanurasana')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }
}
