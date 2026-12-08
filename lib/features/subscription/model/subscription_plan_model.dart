// lib/features/subscription/model/subscription_plan_model.dart

class SubscriptionPlanModel {
  final int id;
  final String name;
  final String planType;
  final double price;
  final String billingCycle;
  final int? durationDays;
  final Map<String, dynamic> features;
  final bool isActive;
  final String? googleProductId;
  /// Play base plan id (e.g. `edumon-001`), not the subscription product id.
  final String? googleBasePlanId;
  final String? appleProductId;

  const SubscriptionPlanModel({
    required this.id,
    required this.name,
    required this.planType,
    required this.price,
    required this.billingCycle,
    this.durationDays,
    required this.features,
    required this.isActive,
    this.googleProductId,
    this.googleBasePlanId,
    this.appleProductId,
  });

  bool get isFree => price == 0;

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanModel(
      id: json['id'] as int,
      name: json['name'] as String,
      planType: json['plan_type'] as String,
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      billingCycle: json['billing_cycle'] as String,
      durationDays: json['duration_days'] == null
          ? null
          : int.tryParse(json['duration_days'].toString()),
      features: (json['features'] as Map<String, dynamic>?) ?? {},
      isActive: json['is_active'] as bool? ?? true,
      googleProductId: _optionalProductId(json['google_product_id']),
      googleBasePlanId: _optionalProductId(json['google_base_plan_id']),
      appleProductId: _optionalProductId(json['apple_product_id']),
    );
  }

  static String? _optionalProductId(Object? raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    return s.isEmpty ? null : s;
  }

  String get priceLabel {
    if (isFree) return 'Free';
    if (billingCycle == 'monthly') return '₹${price.toStringAsFixed(0)}/mo';
    if (billingCycle == 'yearly') return '₹${price.toStringAsFixed(0)}/yr';
    if (billingCycle == 'custom_days') {
      final days = durationDays ?? 1;
      return days == 1
          ? '₹${price.toStringAsFixed(0)}/day'
          : '₹${price.toStringAsFixed(0)}/$days days';
    }
    return '₹${price.toStringAsFixed(0)}';
  }

  List<String> get featureList {
    return features.entries
        .where((e) => e.value == true && _featureLabels.containsKey(e.key))
        .map((e) => _featureLabel(e.key))
        .toList();
  }

  static const _featureLabels = {
    'yoga': 'Yoga Routines',
    'games': 'Fitness Games',
    'premium_routines': 'All Premium Routines',
    'ai_analysis': 'AI Pose Camera',
    'meditation': 'Meditation & Breathing',
    'step_history': 'Full Step History',
    'full_activity': 'Complete Activity History',
    'leaderboard': 'Leaderboard Access',
    'custom_routines': 'Custom Routines Builder',
  };

  static String _featureLabel(String key) {
    return _featureLabels[key] ?? key;
  }
}
