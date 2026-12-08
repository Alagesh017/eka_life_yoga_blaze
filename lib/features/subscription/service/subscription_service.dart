// lib/features/subscription/service/subscription_service.dart

import 'dart:developer';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../model/subscription_plan_model.dart';

class SubscriptionService extends GetxService {
  Dio get _dio => Get.find<APIClient>().dioClient;

  // ── Endpoints ──────────────────────────────────────────────────────────────
  static String get _plansUrl =>
      '${EnvConfig.baseUrl}/subscriptions/individual/plans';
  static String get _orderUrl =>
      '${EnvConfig.baseUrl}/subscriptions/individual/create-order';
  static String get _verifyUrl =>
      '${EnvConfig.baseUrl}/subscriptions/individual/verify-payment';
  static String get _verifyStoreUrl =>
      '${EnvConfig.baseUrl}/subscriptions/individual/verify-store-purchase';
  static String get _myPlanUrl =>
      '${EnvConfig.baseUrl}/subscriptions/individual/my-plan';
  static String get _availableMeditationsUrl =>
      '${EnvConfig.baseUrl}/subscriptions/individual/available-meditations';

  // ── 1. Fetch all individual plans ─────────────────────────────────────────
  Future<List<SubscriptionPlanModel>> fetchPlans() async {
    try {
      final res = await _dio.get(_plansUrl);
      final list = (res.data['plans'] as List? ?? []);
      return list
          .map((e) => SubscriptionPlanModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      log('SubscriptionService.fetchPlans error: $e');
      return [];
    }
  }

  // ── 2. Create Razorpay order ───────────────────────────────────────────────
  Future<Map<String, dynamic>?> createOrder(int planId) async {
    try {
      final res = await _dio.post(_orderUrl, data: {'plan_id': planId});
      if (res.data['status'] == 'success') {
        return res.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      log('SubscriptionService.createOrder error: $e');
      return null;
    }
  }

  // ── 3. Verify Google Play / App Store purchase ───────────────────────────
  Future<Map<String, dynamic>?> verifyStorePurchase({
    required int planId,
    required String platform,
    required String productId,
    required String verificationData,
    String? localVerificationData,
    String? purchaseId,
    String? transactionDate,
  }) async {
    try {
      final res = await _dio.post(_verifyStoreUrl, data: {
        'plan_id': planId,
        'platform': platform,
        'product_id': productId,
        'verification_data': verificationData,
        if (localVerificationData != null)
          'local_verification_data': localVerificationData,
        if (purchaseId != null) 'purchase_id': purchaseId,
        if (transactionDate != null) 'transaction_date': transactionDate,
      });
      if (res.data['status'] == 'success') {
        return res.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      log('SubscriptionService.verifyStorePurchase error: $e');
      return null;
    }
  }

  // ── 4. Verify Razorpay payment (legacy / non-mobile) ─────────────────────
  Future<Map<String, dynamic>?> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    try {
      final res = await _dio.post(_verifyUrl, data: {
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      });
      if (res.data['status'] == 'success') {
        return res.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      log('SubscriptionService.verifyPayment error: $e');
      return null;
    }
  }

  // ── 4. Activate free plan directly ───────────────────────────────────────
  Future<bool> activateFreePlan(int planId) async {
    try {
      final res = await _dio.post(_orderUrl, data: {'plan_id': planId});
      return res.data['status'] == 'success';
    } catch (e) {
      log('SubscriptionService.activateFreePlan error: $e');
      return false;
    }
  }

  // ── 5. Get current user's plan ───────────────────────────────────────────
  Future<Map<String, dynamic>?> fetchMyPlan() async {
    try {
      final res = await _dio.get(_myPlanUrl);
      return res.data as Map<String, dynamic>;
    } catch (e) {
      log('SubscriptionService.fetchMyPlan error: $e');
      return null;
    }
  }

  // ── 6. Get meditation features available for user's plan ─────────────────
  Future<Map<String, dynamic>> fetchAvailableMeditations() async {
    try {
      final res = await _dio.get(_availableMeditationsUrl);
      if (res.data['status'] == 'success') {
        final features =
            res.data['meditation_features'] as Map<String, dynamic>?;
        return features ?? <String, dynamic>{};
      }
      return <String, dynamic>{};
    } catch (e) {
      log('SubscriptionService.fetchAvailableMeditations error: $e');
      return <String, dynamic>{};
    }
  }
}
