import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/http_client_interface/request_from_uri.dart';

class YogaCategoryController extends GetxController {
  var categories = <String>[].obs;
  var selectedCategory = ''.obs;
  var posesByCategory = <String, List<String>>{}.obs;

  @override
  void onInit() {
    super.onInit();
    fetchCategories();
  }

  void fetchCategories() async {
    try {
      final response = await resolveApiClient()
          .get(
            const RequestObject(uri: URIConstants.category),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException('Connection timed out'),
          );
      if (response is Map && response['categories'] != null) {
        categories.assignAll(List<String>.from(response['categories'] as List));
      }
    } on TimeoutException catch (_) {
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  Future<void> fetchPosesForCategory(String categoryId) async {
    try {
      final email = Globals.sharedPreferences.getString('email');
      final query = <String, dynamic>{};
      if (email != null && email.isNotEmpty) {
        query['email'] = email;
      }
      final response = await resolveApiClient()
          .get(
            RequestObject(
              uri: URIConstants.yogaMainCategory(categoryId),
              queryParameters: query,
            ),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException('Connection timed out'),
          );
      if (response is Map && response['poses'] != null) {
        posesByCategory[categoryId] =
            List<String>.from(response['poses'] as List);
      }
    } on TimeoutException catch (_) {
    } catch (e) {
      debugPrint('Error fetching poses for category $categoryId: $e');
    }
  }

  List<String> getPosesForCategory(String category) {
    return posesByCategory[category] ?? [];
  }
}