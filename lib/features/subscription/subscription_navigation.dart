import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/core/config/product_ui_config.dart';
import '../../app/navigation/routes/routes.dart';

void pushSubscriptionPlans(BuildContext context) {
  if (ProductUiConfig.hideSubscriptionUi) return;
  context.push(Routes.subscriptionPlan);
}
