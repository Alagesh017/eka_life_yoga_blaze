import 'dart:io';

import 'package:get/get.dart';

import '../model/subscription_plan_model.dart';

/// Placeholder while native store SDKs are not linked (no pub plugin / no billing).
class StorePurchaseService extends GetxService {
  final RxMap<String, String> storePricesByProductId = <String, String>{}.obs;

  static String? productIdForPlan(SubscriptionPlanModel plan) {
    if (Platform.isAndroid) return plan.googleProductId;
    if (Platform.isIOS) return plan.appleProductId;
    return null;
  }

  String? priceLabelForPlan(SubscriptionPlanModel plan) {
    final productId = productIdForPlan(plan);
    if (productId == null || productId.isEmpty) return null;
    return storePricesByProductId[productId];
  }

  Future<bool> get isStoreAvailable async => false;

  Future<void> refreshStoreProducts(List<SubscriptionPlanModel> plans) async {}

  Future<PurchaseStartResult> purchasePlan(SubscriptionPlanModel plan) async {
    return PurchaseStartResult.storeUnavailable;
  }

  Future<void> restorePurchases() async {}
}

enum PurchaseStartResult {
  started,
  storeUnavailable,
  missingProductId,
  missingOfferToken,
  productNotFound,
  requestFailed,
  unsupported,
}
