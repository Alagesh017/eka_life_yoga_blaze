import 'dart:developer';

import 'package:get/get.dart';

import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../model/subscription_plan_model.dart';

/// B2B organisation plans for org admins (member JWT).
class OrgB2bSubscriptionService {
  APIClient get _api => Get.find<APIClient>();

  static const _plansUri = '/subscriptions/org/plans';
  static const _orderUri = '/subscriptions/org/create-order';
  static const _verifyUri = '/subscriptions/org/verify-payment';
  static const _directUri = '/subscriptions/org/direct-subscribe';

  Future<Map<String, dynamic>?> fetchPlansPayload() async {
    try {
      final res = await _api.get(
        const RequestObject(uri: _plansUri),
        protected: true,
      );
      if (res['status'] == 'success') {
        return res;
      }
      log(
        'OrgB2bSubscriptionService.fetchPlansPayload: '
        '${res['error'] ?? res['message'] ?? 'unknown error'}',
      );
      return null;
    } catch (e) {
      log('OrgB2bSubscriptionService.fetchPlansPayload error: $e');
      return null;
    }
  }

  Future<List<SubscriptionPlanModel>> fetchPlans() async {
    final payload = await fetchPlansPayload();
    final list = payload?['plans'] as List? ?? [];
    return list
        .map((e) => SubscriptionPlanModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>?> createOrder(int planId) async {
    try {
      final res = await _api.post(
        RequestObject(
          uri: _orderUri,
          payload: {'plan_id': planId},
        ),
        protected: true,
      );
      if (res['status'] == 'success') {
        return res;
      }
      return null;
    } catch (e) {
      log('OrgB2bSubscriptionService.createOrder error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    required String startDate,
    required String endDate,
    int? maxUsers,
    int? maxTrainers,
  }) async {
    try {
      final res = await _api.post(
        RequestObject(
          uri: _verifyUri,
          payload: {
            'razorpay_order_id': orderId,
            'razorpay_payment_id': paymentId,
            'razorpay_signature': signature,
            'start_date': startDate,
            'end_date': endDate,
            if (maxUsers != null) 'max_users': maxUsers,
            if (maxTrainers != null) 'max_trainers': maxTrainers,
          },
        ),
        protected: true,
      );
      if (res['status'] == 'success') {
        return res;
      }
      return null;
    } catch (e) {
      log('OrgB2bSubscriptionService.verifyPayment error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> directSubscribe({
    required int planId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final res = await _api.post(
        RequestObject(
          uri: _directUri,
          payload: {
            'plan_id': planId,
            'start_date': startDate,
            'end_date': endDate,
          },
        ),
        protected: true,
      );
      if (res['status'] == 'success') {
        return res;
      }
      return null;
    } catch (e) {
      log('OrgB2bSubscriptionService.directSubscribe error: $e');
      return null;
    }
  }
}
