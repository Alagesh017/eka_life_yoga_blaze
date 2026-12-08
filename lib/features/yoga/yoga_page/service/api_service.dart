// ignore_for_file: prefer_final_fields

import 'dart:async';

import 'package:get/get.dart';

import '../../../../app/core/api_end_points/uri_constants.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';
import '../../../../app/core/http_client_interface/request_from_uri.dart';
import '../model/exercise_model.dart';

class ApiService extends GetxService {
  static const String _imageBaseUrl =
      'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

  Future<List<Exercise>> fetchYogaData() async {
    try {
      final response = await resolveApiClient()
          .get(
            const RequestObject(
              uri: URIConstants.yogaList,
              timeout: Duration(seconds: 10),
            ),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException('Connection timed out'),
          );
      if (response is Map && response['data'] is List) {
        final List<dynamic> data = response['data'] as List;
        return data.map((json) {
          final fullImagePath = _imageBaseUrl + json['imagePath'];
          return Exercise.fromJson({
            ...json,
            'imagePath': fullImagePath,
          });
        }).toList();
      }
      throw Exception('Failed to load yoga data');
    } on TimeoutException catch (_) {
      throw Exception('Connection timed out. Please check your network.');
    } catch (e) {
      throw Exception('Error fetching yoga data: $e');
    }
  }
}