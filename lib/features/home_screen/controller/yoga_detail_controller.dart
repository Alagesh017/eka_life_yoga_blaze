import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'dart:async';

import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../utils/performance_logger.dart';
import '../service/yoga_service.dart';

class YogaDetailController extends GetxController {
  final Rxn<Map<String, dynamic>> yogaData = Rxn<Map<String, dynamic>>();
  final RxnString detailsLoadError = RxnString();
  final RxBool isFetchingDetails = false.obs;
  final RxBool isVideoLoaded = false.obs;
  final RxBool isVideoInitialized = false.obs;
  final RxBool isBuffering = false.obs;
  final RxBool isPlaying = false.obs;
  final RxnString videoError = RxnString();

  final Rxn<Uint8List> videoThumbnail = Rxn<Uint8List>();
  final RxBool isLoadingThumbnail = false.obs;

  final Rxn<VideoPlayerController> videoController =
      Rxn<VideoPlayerController>();

  // Public methods
  Future<void> fetchYogaDetails(String yogaName, {int? yogaId}) async {
    PerformanceLogger.start('Yoga Detail Page Load');
    detailsLoadError.value = null;
    isFetchingDetails.value = true;

    final cached = _findCachedYoga(yogaName, yogaId: yogaId);
    if (cached != null) {
      yogaData.value = cached;
      _prepareVideoMediaInBackground();
    }

    var fetchTimerEnded = false;
    try {
      PerformanceLogger.start('Fetch Yoga Data API');
      final apiClient = Get.find<APIClient>();
      final email = Globals.sharedPreferences.getString('email');
      final uri = yogaId != null
          ? '/yoga_main/$yogaId'
          : '/yoga_main/title/${Uri.encodeComponent(yogaName)}';
      final uriWithEmail = email != null && email.isNotEmpty
          ? '$uri?email=${Uri.encodeComponent(email)}'
          : uri;
      final resp = await apiClient.get(
        RequestObject(
          uri: uriWithEmail,
          timeout: const Duration(seconds: 6),
        ),
        protected: false,
      );
      PerformanceLogger.end('Fetch Yoga Data API');
      fetchTimerEnded = true;

      final data = _extractYogaData(resp);
      if (data != null) {
        yogaData.value = data;
        _prepareVideoMediaInBackground();
      } else {
        final fallback = await _findYogaFromCatalog(yogaName, yogaId: yogaId);
        if (fallback != null) {
          yogaData.value = fallback;
          _prepareVideoMediaInBackground();
        } else if (cached == null) {
          detailsLoadError.value =
              'Failed to load yoga details. The server returned an empty response.';
        }
      }
    } on TimeoutException catch (_) {
      if (!fetchTimerEnded) PerformanceLogger.end('Fetch Yoga Data API');
      final fallback = await _findYogaFromCatalog(yogaName, yogaId: yogaId);
      if (fallback != null) {
        yogaData.value = fallback;
        _prepareVideoMediaInBackground();
      } else if (cached == null) {
        detailsLoadError.value =
            'Connection timed out. The server took too long to respond.';
      }
    } catch (e) {
      if (!fetchTimerEnded) PerformanceLogger.end('Fetch Yoga Data API');
      final fallback = await _findYogaFromCatalog(yogaName, yogaId: yogaId);
      if (fallback != null) {
        yogaData.value = fallback;
        _prepareVideoMediaInBackground();
      } else if (cached == null) {
        detailsLoadError.value =
            'Unable to reach the server. Check your connection and try again.';
      }
    } finally {
      isFetchingDetails.value = false;
      PerformanceLogger.end('Yoga Detail Page Load');
    }
  }

  Map<String, dynamic>? _findCachedYoga(String yogaName, {int? yogaId}) {
    try {
      if (!Get.isRegistered<YogaService>()) return null;
      final catalog = Get.find<YogaService>().getCachedYogaMainSync();
      return _findYogaInCatalog(catalog, yogaName, yogaId: yogaId);
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> _findYogaFromCatalog(
    String yogaName, {
    int? yogaId,
  }) async {
    try {
      if (!Get.isRegistered<YogaService>()) return null;
      final cachedCatalog = Get.find<YogaService>().getCachedYogaMainSync();
      final cachedMatch =
          _findYogaInCatalog(cachedCatalog, yogaName, yogaId: yogaId);
      if (cachedMatch != null) return cachedMatch;

      final apiClient = Get.find<APIClient>();
      final email = Globals.sharedPreferences.getString('email');
      final uriWithEmail = email != null && email.isNotEmpty
          ? '/yoga_main?email=${Uri.encodeComponent(email)}'
          : '/yoga_main';
      final resp = await apiClient.get(
        RequestObject(uri: uriWithEmail),
        protected: false,
      );
      final data = resp['data'];
      if (data is List) {
        return _findYogaInCatalog(
          List<Map<String, dynamic>>.from(data),
          yogaName,
          yogaId: yogaId,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _findYogaInCatalog(
    List<Map<String, dynamic>> catalog,
    String yogaName, {
    int? yogaId,
  }) {
    if (yogaId != null) {
      for (final item in catalog) {
        final id = int.tryParse('${item['id'] ?? item['yoga_id'] ?? ''}');
        if (id == yogaId) return Map<String, dynamic>.from(item);
      }
    }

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
    return _normalizeYogaName(value)
        .replaceAll('anjeneyasana', 'anjaneyasana')
        .replaceAll('anjene', 'anjane')
        .replaceAll('dhanuradana', 'dhanurasana')
        .replaceAll('dhanuraadana', 'dhanurasana')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  String _normalizeYogaName(String value) {
    return value
        .toLowerCase()
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Map<String, dynamic>? _extractYogaData(Map<String, dynamic> resp) {
    final data = resp['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (resp.isNotEmpty) return resp;
    return null;
  }

  void _prepareVideoMediaInBackground() {
    // Video is loaded only when the user expands the video section on the detail page.
  }

  /// Call when the user opens the collapsible video section (not on page load).
  Future<void> prepareVideoForDisplay() async {
    final data = yogaData.value;
    if (data == null || data['videoPath'] == null) return;
    if (isVideoInitialized.value && videoController.value != null) return;

    await PerformanceLogger.measure(
      'Generate Video Thumbnail',
      generateVideoThumbnail,
    );
    await PerformanceLogger.measure(
      'Initialize Video Player',
      () => initializeAndPlayVideo(autoPlay: false),
    );
  }

  void releaseVideoPlayer() {
    final ctrl = videoController.value;
    if (ctrl != null) {
      try {
        ctrl.pause();
      } catch (_) {}
      try {
        ctrl.dispose();
      } catch (_) {}
    }
    videoController.value = null;
    isPlaying.value = false;
    isVideoInitialized.value = false;
    isVideoLoaded.value = false;
    isBuffering.value = false;
    videoError.value = null;
  }

  Future<void> generateVideoThumbnail() async {
    final data = yogaData.value;
    if (data == null || data['videoPath'] == null || isLoadingThumbnail.value) {
      return;
    }
    isLoadingThumbnail.value = true;
    final String videoUrl =
        'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/${data['videoPath']}';
    try {
      final Uint8List? bytes = await VideoThumbnail.thumbnailData(
        video: videoUrl,
        imageFormat: ImageFormat.WEBP,
        maxWidth: 400,
        quality: 75,
      );
      videoThumbnail.value = bytes;
    } catch (_) {
      // ignore
    } finally {
      isLoadingThumbnail.value = false;
    }
  }

  Future<void> initializeAndPlayVideo({bool autoPlay = true}) async {
    final data = yogaData.value;
    if (data == null || data['videoPath'] == null) {
      videoError.value = 'Video path not found.';
      return;
    }
    final String videoUrl =
        'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/${data['videoPath']}';

    await videoController.value?.dispose();

    isVideoLoaded.value = true;
    isBuffering.value = true;
    isVideoInitialized.value = false;
    videoError.value = null;

    final ctrl = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
    videoController.value = ctrl;

    try {
      await ctrl.initialize();
      isVideoInitialized.value = true;
      isBuffering.value = false;
      await ctrl.setLooping(true);
      if (autoPlay) {
        await ctrl.play();
      }
      // listen for buffering and play state changes
      ctrl.addListener(() {
        if (ctrl.value.isInitialized) {
          if (isBuffering.value != ctrl.value.isBuffering) {
            isBuffering.value = ctrl.value.isBuffering;
          }
          // update reactive play state so UI can respond
          if (isPlaying.value != ctrl.value.isPlaying) {
            isPlaying.value = ctrl.value.isPlaying;
          }
        }
      });
    } catch (e) {
      videoError.value = 'Failed to load video.';
      isBuffering.value = false;
    }
  }

  void toggleVideoPlayPause() {
    final ctrl = videoController.value;
    if (ctrl != null && ctrl.value.isInitialized) {
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      } else {
        ctrl.play();
      }
      // update reactive flag immediately
      isPlaying.value = ctrl.value.isPlaying;
    }
  }

  @override
  void onClose() {
    videoController.value?.dispose();
    isPlaying.value = false;
    isVideoInitialized.value = false;
    super.onClose();
  }
}
