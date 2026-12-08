// lib/features/yoga/camera_view/services/yoga_review_service.dart
import 'package:get/get.dart';
import '../../../../app/core/api_end_points/uri_constants.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../../app/core/http_client_interface/models/request_object.dart';

class YogaReviewService extends GetxService {
  final APIClient _api;
  YogaReviewService(this._api);

  Future<void> addYogaReviewMain({
    required String userId,      // NEW
    required String date,
    required String yogaName,    // backend expects 'yoga_name'
    required String rating,      // "best" | "better" | "good"
    String? comments,
  }) async {
    await _api.post(
      RequestObject(
        uri: URIConstants.yogaReviewMain,
        payload: {
          'user_id': userId,           // include user id (email)
          'date': date,
          'yoga_name': yogaName,
          'rating': rating,
          if (comments != null && comments.trim().isNotEmpty) 'comments': comments.trim(),
        },
      ),
      protected: true,
    );
  }
}
