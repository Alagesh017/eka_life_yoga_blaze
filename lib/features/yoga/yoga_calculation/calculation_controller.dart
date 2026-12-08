// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'calculation_service.dart';

class CalculationController extends GetxController {
  late final CalculationService _calculationService;

  // Observable state
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxMap<String, String> yogaLogicCache = <String, String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    _calculationService = Get.find<CalculationService>();
  }

  String _cacheKey(int yogaCodeId) => 'id:$yogaCodeId';

  /// Get yoga logic code by yoga_code_id (cached unless [forceRefresh]).
  Future<Map<String, String>?> getYogaLogicCode({
    required int yogaCodeId,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _cacheKey(yogaCodeId);

    try {
      isLoading.value = true;
      errorMessage.value = '';

      if (forceRefresh) {
        yogaLogicCache.remove(cacheKey);
      }

      if (!forceRefresh && yogaLogicCache.containsKey(cacheKey)) {
        final cachedCode = yogaLogicCache[cacheKey]!;
        isLoading.value = false;
        if (kDebugMode) {
          debugPrint(
            '[YogaCodeFetch] OK fetched=true source=app_memory_cache '
            'yogaCodeId=$yogaCodeId (no HTTP — clear app data to refetch)',
          );
        }
        return {
          'dartLogicCode': cachedCode,
          'expectedHash': '',
        };
      }

      final result = await _calculationService.getYogaLogicCode(
        yogaCodeId: yogaCodeId,
      );

      if (result != null && result['dartLogicCode'] != null) {
        yogaLogicCache[cacheKey] = result['dartLogicCode']!;
        isLoading.value = false;
        return Map<String, String>.from(result);
      }

      isLoading.value = false;
      final serviceMsg = _calculationService.lastErrorMessage;
      errorMessage.value = (serviceMsg != null && serviceMsg.isNotEmpty)
          ? serviceMsg
          : 'Failed to load AI yoga logic. Check your connection and try again.';
      return null;
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Failed to fetch yoga logic: $e';
      return null;
    }
  }

  void clearCacheFor({required int yogaCodeId}) {
    yogaLogicCache.remove(_cacheKey(yogaCodeId));
  }

  /// Clear all cached logic
  void clearAllCache() {
    yogaLogicCache.clear();
  }

  /// Get cached exercises
  List<String> getCachedExercises() {
    return yogaLogicCache.keys.toList();
  }

  bool isCachedFor({required int yogaCodeId}) {
    return yogaLogicCache.containsKey(_cacheKey(yogaCodeId));
  }

  @override
  void onClose() {
    // Clear cache on controller disposal
    yogaLogicCache.clear();
    super.onClose();
  }
}
