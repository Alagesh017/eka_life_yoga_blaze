// lib/features/subscription/controller/subscription_controller.dart

import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/config/product_ui_config.dart';
import '../model/subscription_plan_model.dart';
import '../service/org_b2b_subscription_service.dart';
import '../service/subscription_service.dart';
import '../../../app/core/org/org_membership_prefs.dart';
import 'pro_approval_controller.dart';

class SubscriptionController extends GetxController {
  static SubscriptionController get to => Get.find();
  static const int _legacyExpiryHour = 20;
  static const int _legacyExpiryMinute = 0;
  static const int _legacyExpirySecond = 0;

  final _service = SubscriptionService();
  final _orgB2bService = OrgB2bSubscriptionService();
  static const String _kHasSubscription = 'has_subscription';
  static const String _kIsPro = 'is_pro';
  static const String _kPlanName = 'plan_name';
  static const String _kPlanExpiresAt = 'plan_expires_at';
  static const String _kSubscriptionId = 'subscription_id';
  static const String _kSubscriptionFeatures = 'subscription_features';

  static const String _kB2bHasSubscription = 'b2b_has_subscription';
  static const String _kB2bIsPro = 'b2b_is_pro';
  static const String _kB2bPlanName = 'b2b_plan_name';
  static const String _kB2bPlanExpiresAt = 'b2b_plan_expires_at';
  static const String _kB2bSubscriptionId = 'b2b_subscription_id';
  static const String _kB2bSubscriptionFeatures = 'b2b_subscription_features';
  static const String _kMeditationFeatures = 'meditation_features';

  final RxList<SubscriptionPlanModel> plans = <SubscriptionPlanModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isProcessingPayment = false.obs;
  final Rx<SubscriptionPlanModel?> selectedPlan = Rx(null);
  final RxString errorMessage = ''.obs;
  final Rx<Map<String, dynamic>?> currentSubscription = Rx(null);
  /// Bumps when org B2B plan label in prefs changes (org admin has no member sub).
  final RxInt orgPlanBadgeVersion = 0.obs;
  final RxString remainingTime = ''.obs;

  static void notifyOrgPlanBadgeChanged() {
    try {
      if (Get.isRegistered<SubscriptionController>()) {
        Get.find<SubscriptionController>().orgPlanBadgeVersion.value++;
      }
    } catch (_) {}
  }

  static bool get _skipSubscriptionNetwork => ProductUiConfig.hideSubscriptionUi;

  /// Clears org + subscription prefs for the current session (logout / before login).
  static Future<void> clearSessionSubscriptionAndOrgCache() async {
    final prefs = Globals.sharedPreferences;
    await prefs.remove(_kHasSubscription);
    await prefs.remove(_kIsPro);
    await prefs.remove(_kPlanName);
    await prefs.remove(_kPlanExpiresAt);
    await prefs.remove(_kSubscriptionId);
    await prefs.remove(_kSubscriptionFeatures);
    await prefs.remove(_kB2bHasSubscription);
    await prefs.remove(_kB2bIsPro);
    await prefs.remove(_kB2bPlanName);
    await prefs.remove(_kB2bPlanExpiresAt);
    await prefs.remove(_kB2bSubscriptionId);
    await prefs.remove(_kB2bSubscriptionFeatures);
    await OrgMembershipPrefs.clear();
    notifyOrgPlanBadgeChanged();
  }
  final RxMap<String, dynamic> meditationFeatures = <String, dynamic>{}.obs;
  final RxBool isMeditationFeaturesLoading = false.obs;
  Timer? _countdownTimer;

  @override
  void onInit() {
    super.onInit();
    _loadMeditationFeaturesFromCache();
    if (!_skipSubscriptionNetwork) {
      loadPlans();
    }
  }

  @override
  void onClose() {
    _countdownTimer?.cancel();
    super.onClose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    final payload = currentSubscription.value;
    final sub = _asMap(payload?['subscription']);
    if (sub == null) {
      remainingTime.value = '';
      return;
    }
    final expiryTime = parseSubscriptionExpiry(
      endDate: sub['end_date']?.toString(),
      endTime: sub['start_time']?.toString(),
      expiresAtUtc: sub['expires_at_utc']?.toString(),
    );
    if (expiryTime == null) {
      remainingTime.value = '';
      return;
    }

    _updateCountdown(expiryTime);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateCountdown(expiryTime);
    });
  }

  void _updateCountdown(DateTime expiryTime) {
    final now = DateTime.now();
    final difference = expiryTime.difference(now);

    if (difference.isNegative || difference.inSeconds == 0) {
      remainingTime.value = '00d 00h 00m 00s';
      _countdownTimer?.cancel();
      loadPlans(); // Refresh plans when countdown ends
      return;
    }

    final days = difference.inDays;
    final hours = difference.inHours.remainder(24);
    final minutes = difference.inMinutes.remainder(60);
    final seconds = difference.inSeconds.remainder(60);

    remainingTime.value =
        '${days.toString().padLeft(2, '0')}d ${hours.toString().padLeft(2, '0')}h ${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';
  }

  void _stopCountdown() {
    _countdownTimer?.cancel();
    remainingTime.value = '';
  }

  Future<void> loadPlans() async {
    if (_skipSubscriptionNetwork) return;
    isLoading.value = true;
    errorMessage.value = '';
    try {
      if (OrgMembershipPrefs.showOrgB2bSubscriptionInApp) {
        final payload = await _orgB2bService.fetchPlansPayload();
        if (payload == null) {
          errorMessage.value =
              'Failed to load organisation plans. Sign in as org admin with the same email as the portal.';
          plans.clear();
          return;
        }
        final list = payload['plans'] as List? ?? [];
        final fetched = <SubscriptionPlanModel>[];
        for (final item in list) {
          if (item is! Map) continue;
          try {
            fetched.add(
              SubscriptionPlanModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            );
          } catch (_) {}
        }
        plans.assignAll(fetched);
        final active = payload['active_subscription'];
        if (active is Map<String, dynamic>) {
          currentSubscription.value = {
            'has_plan': true,
            'subscription': active,
          };
          _startCountdown();
        } else {
          currentSubscription.value = {'has_plan': false};
          _stopCountdown();
        }
        if (fetched.isEmpty && list.isNotEmpty) {
          errorMessage.value = 'Plans loaded but could not be parsed.';
        } else if (fetched.isEmpty) {
          errorMessage.value = 'No B2B plans are active on the server yet.';
        }
        if (fetched.isNotEmpty) {
          selectedPlan.value = fetched.first;
        }
        return;
      }

      final fetched = await _service.fetchPlans();
      plans.assignAll(fetched);
      
      // Fetch current user's subscription
      await _fetchCurrentSubscription();

      // Refresh meditation features (tied to the plan)
      await refreshMeditationFeatures();

      // If user has an active subscription, pre-select that plan
      if (currentSubscription.value != null) {
        final planId =
            currentSubscription.value!['subscription']?['plan']?['id'];
        if (planId != null) {
          selectedPlan.value = plans.firstWhereOrNull((p) => p.id == planId);
        }
      }

      if (selectedPlan.value == null && fetched.isNotEmpty) {
        // Pre-select first plan (usually Free)
        selectedPlan.value = fetched.first;
      }
    } catch (e) {
      errorMessage.value = 'Failed to load plans. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchCurrentSubscription() async {
    try {

      final data = await _service.fetchMyPlan();
      currentSubscription.value = data;

      // Always run the payload application so SharedPreferences stay in sync
      // with the server — this is what actually clears the stale plan name /
      // has_subscription flags after a cancel/expire, refreshes pro-approval
      // flags, etc. Instance-level fetch → same payload pipeline as startup.
      if (data != null) {
        await _applyMyPlanPayload(data);
      }

      if (data != null && data['has_plan'] == true) {
        _startCountdown();
      } else {
        _stopCountdown();
      }
    } catch (e) {
      _stopCountdown();
      // Silent fail, don't break the UI
    }
  }

  /// Load cached meditation features from SharedPreferences (instant UI paint
  /// before the network round-trip completes).
  void _loadMeditationFeaturesFromCache() {
    try {
      final raw = Globals.sharedPreferences.getString(_kMeditationFeatures);
      if (raw != null && raw.isNotEmpty) {
        final cached = jsonDecode(raw);
        if (cached is Map) {
          meditationFeatures.assignAll(Map<String, dynamic>.from(cached));
        }
      }
    } catch (_) {
      // ignore cache errors
    }
  }

  /// Hit the backend and refresh the [meditationFeatures] Rx map + cache it.
  /// This is called automatically from [loadPlans], which is the single
  /// trigger used by home-screen refresh, app-lifecycle resume, and
  /// dependency-change refresh — so all three paths now stay in sync.
  Future<void> refreshMeditationFeatures() async {
    if (isMeditationFeaturesLoading.value) return;
    isMeditationFeaturesLoading.value = true;
    try {
      final features = await _service.fetchAvailableMeditations();
      meditationFeatures.assignAll(features);
      try {
        await Globals.sharedPreferences.setString(
          _kMeditationFeatures,
          jsonEncode(features),
        );
      } catch (_) {
        // ignore cache-write errors
      }
    } catch (e) {
      // print('❌ Error refreshing meditation features: $e');
    } finally {
      isMeditationFeaturesLoading.value = false;
    }
  }

  void selectPlan(SubscriptionPlanModel plan) {
    selectedPlan.value = plan;
  }

  /// Called after successful payment verification OR free plan activation.
  Future<void> saveSubscriptionLocally({
    required bool isPro,
    required String planName,
    String? expiresAt,
    int? subscriptionId,
    Map<String, dynamic>? features,
  }) async {
    await Globals.sharedPreferences.setBool(_kHasSubscription, true);
    await Globals.sharedPreferences.setBool(_kIsPro, isPro);
    await Globals.sharedPreferences.setString(_kPlanName, planName);
    if (expiresAt != null) {
      await Globals.sharedPreferences.setString(_kPlanExpiresAt, expiresAt);
    }
    if (subscriptionId != null) {
      await Globals.sharedPreferences.setInt(_kSubscriptionId, subscriptionId);
    }
    if (features != null) {
      await Globals.sharedPreferences
          .setString(_kSubscriptionFeatures, jsonEncode(features));
    }
    await scheduleExpiryReminderFromPrefs();
  }

  /// Check server and refresh local subscription state (called after login).
  Future<void> syncSubscriptionFromServer() => sync();

  /// Static version — callable without a controller instance (e.g. at startup).
  static Future<void> sync() async {
    if (_skipSubscriptionNetwork) return;
    try {
      final data = await SubscriptionService().fetchMyPlan();
      if (data == null) return;
      await _applyMyPlanPayload(data);
    } catch (_) {
      // Silent fail — don't break app startup on network error
    }
  }

  /// Before [runApp]: refresh subscription flags from API using [TokenStorage] + Dio
  /// (no GetX [APIClient] yet). Stops cold starts from sending users with an active
  /// server plan to the paywall because local `has_subscription` was stale.
  static Future<void> bootstrapSyncIfLoggedIn() async {
    if (_skipSubscriptionNetwork) return;
    try {
      final isLoggedIn =
          Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
      if (!isLoggedIn) return;
      final isFirstTimeUser =
          Globals.sharedPreferences.getBool('first_time_user') ?? true;
      if (isFirstTimeUser) return;

      final storage = TokenStorage();
      if (!await storage.hasTokens()) return;

      Future<void> tryApplyWithAccess(String access) async {
        final dio = Dio(BaseOptions(
          baseUrl: EnvConfig.baseUrl,
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Authorization': 'Bearer $access',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ));
        final url = '${EnvConfig.baseUrl}/subscriptions/individual/my-plan';
        final res = await dio.get<Map<String, dynamic>>(url);
        final body = res.data;
        if (body != null) {
          await _applyMyPlanPayload(Map<String, dynamic>.from(body));
        }
      }

      var access = await storage.readAccess();
      if (access == null || access.isEmpty) return;

      try {
        await tryApplyWithAccess(access);
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) {
          final refreshed = await _bootstrapRefreshAccessToken(storage);
          if (!refreshed) return;
          access = await storage.readAccess();
          if (access == null || access.isEmpty) return;
          await tryApplyWithAccess(access);
        }
      }
    } catch (_) {
      // keep cached prefs
    }
  }

  static Future<bool> _bootstrapRefreshAccessToken(TokenStorage storage) async {
    try {
      final refresh = await storage.readRefresh();
      if (refresh == null || refresh.isEmpty) return false;
      final deviceId = await storage.readDeviceId();
      final dio = Dio(BaseOptions(
        baseUrl: EnvConfig.baseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 15),
      ));
      final res = await dio.post<Map<String, dynamic>>(
        URIConstants.refreshToken,
        data: {
          'refresh_token': refresh,
          if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
        },
      );
      final d = res.data;
      if (d == null) return false;
      final newAccess = d['access_token'] ?? d['access'];
      final newRefresh = d['refresh_token'] ?? d['refresh'] ?? refresh;
      if (newAccess is String && newAccess.isNotEmpty) {
        await storage.save(access: newAccess, refresh: newRefresh as String);
        return true;
      }
    } catch (_) {}
    return false;
  }

  static bool _coerceBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      return s == 'true' || s == '1' || s == 'yes';
    }
    return false;
  }

  static Future<void> _applyMyPlanPayload(Map<String, dynamic> data) async {
    final hasPlan = _coerceBool(data['has_plan']);
    final isPro = _coerceBool(data['is_pro']);
    final sub = _asMap(data['subscription']);

    await Globals.sharedPreferences.setBool(_kHasSubscription, hasPlan);
    await Globals.sharedPreferences.setBool(_kIsPro, isPro);

    // Keep the local "re-registration awaiting approval" flag in sync with
    // the server. The /my-plan response carries pro_approval_required, so
    // this also covers the case where the admin re-arms the popup after a
    // hold/cancel — the next /my-plan fetch will re-trigger it.
    try {
      if (Get.isRegistered<ProApprovalController>()) {
        await Get.find<ProApprovalController>().updateFromPayload(data);
      }
    } catch (_) {}

    final prefs = Globals.sharedPreferences;
    if (sub != null) {
      final plan = _asMap(sub['plan']);
      await prefs.setString(_kPlanName, plan?['name'] ?? '');
      final expiresAt = composeSubscriptionExpiryString(
        endDate: sub['end_date']?.toString(),
        endTime: sub['start_time']?.toString(),
        expiresAtUtc: sub['expires_at_utc']?.toString(),
      );
      if (expiresAt != null) {
        await prefs.setString(_kPlanExpiresAt, expiresAt);
      } else {
        await prefs.remove(_kPlanExpiresAt);
      }
      final subId = sub['id'] as int?;
      if (subId != null) {
        await prefs.setInt(_kSubscriptionId, subId);
      } else {
        await prefs.remove(_kSubscriptionId);
      }
      final planFeatures = _asMap(plan?['features']);
      if (planFeatures != null) {
        await prefs.setString(_kSubscriptionFeatures, jsonEncode(planFeatures));
      } else {
        await prefs.remove(_kSubscriptionFeatures);
      }
    } else {
      // Subscription was cancelled / expired / never existed — clear any
      // stale cached B2C plan artifacts so the UI stops showing the old
      // plan name, old subscription id, stale features, etc.
      await prefs.remove(_kPlanName);
      await prefs.remove(_kPlanExpiresAt);
      await prefs.remove(_kSubscriptionId);
      await prefs.remove(_kSubscriptionFeatures);
    }

    final b2b = _asMap(data['b2b_subscription']) ??
        _asMap(data['corporate_subscription']) ??
        _asMap(data['organization_subscription']) ??
        _asMap(data['business_subscription']) ??
        _asMap(data['team_subscription']);
    final b2bHasPlan = _coerceBool(data['has_b2b_plan']) ||
        _coerceBool(data['is_b2b_active']) ||
        _coerceBool(data['has_corporate_plan']) ||
        (b2b != null);
    final b2bIsPro = _coerceBool(data['is_b2b_pro']) ||
        _coerceBool(data['is_corporate_pro']) ||
        _coerceBool(b2b?['is_pro']);

    await Globals.sharedPreferences.setBool(_kB2bHasSubscription, b2bHasPlan);
    await Globals.sharedPreferences.setBool(_kB2bIsPro, b2bIsPro);

    final orgPlanFromApi = data['org_plan_name']?.toString().trim();
    if (orgPlanFromApi != null && orgPlanFromApi.isNotEmpty) {
      await Globals.sharedPreferences.setString(
          'org_plan_name', orgPlanFromApi);
    } else if (!OrgMembershipPrefs.isOrgMember &&
        !OrgMembershipPrefs.isOrgStaff) {
      await Globals.sharedPreferences.remove('org_plan_name');
    }

    if (b2b != null) {
      final b2bPlan = _asMap(b2b['plan']);
      final b2bName =
          b2bPlan?['name']?.toString() ?? b2b['name']?.toString() ?? '';
      await Globals.sharedPreferences.setString(_kB2bPlanName, b2bName);
      if (b2bName.isNotEmpty) {
        await Globals.sharedPreferences.setString('org_plan_name', b2bName);
      }
      final b2bEndDate = b2b['expires_at_utc']?.toString() ??
          b2b['end_date']?.toString() ??
          b2b['expires_at']?.toString();
      if (b2bEndDate != null && b2bEndDate.isNotEmpty) {
        await Globals.sharedPreferences
            .setString(_kB2bPlanExpiresAt, b2bEndDate);
      } else {
        await Globals.sharedPreferences.remove(_kB2bPlanExpiresAt);
      }
      final b2bSubId = b2b['id'] as int?;
      if (b2bSubId != null) {
        await Globals.sharedPreferences.setInt(_kB2bSubscriptionId, b2bSubId);
      } else {
        await Globals.sharedPreferences.remove(_kB2bSubscriptionId);
      }
      final b2bFeatures = _asMap(b2bPlan?['features']) ??
          _asMap(b2b['features']) ??
          _asMap(data['b2b_features']);
      if (b2bFeatures != null) {
        await Globals.sharedPreferences
            .setString(_kB2bSubscriptionFeatures, jsonEncode(b2bFeatures));
      } else {
        await Globals.sharedPreferences.remove(_kB2bSubscriptionFeatures);
      }
    } else if (!b2bHasPlan) {
      // B2B also cancelled — clear stale B2B artifacts
      await prefs.remove(_kB2bPlanName);
      await prefs.remove(_kB2bPlanExpiresAt);
      await prefs.remove(_kB2bSubscriptionId);
      await prefs.remove(_kB2bSubscriptionFeatures);
    }

    await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
    notifyOrgPlanBadgeChanged();
    await scheduleExpiryReminderFromPrefs();
  }

  static Future<void> scheduleExpiryReminderFromPrefs() async {
    // Local notifications were removed. Subscription expiry reminders should be
    // sent through the backend push pipeline if needed.
  }

  static bool get isPro {
    if (ProductUiConfig.hideSubscriptionUi) return true;
    if (_isB2cActive) {
      return Globals.sharedPreferences.getBool(_kIsPro) ?? false;
    }
    if (_isB2bActive) {
      return Globals.sharedPreferences.getBool(_kB2bIsPro) ?? false;
    }
    return false;
  }

  static bool get hasSubscription {
    if (ProductUiConfig.hideSubscriptionUi) return true;
    return _isB2cActive || _isB2bActive;
  }

  /// Returns the locally cached features map for the current plan.
  static Map<String, dynamic> get features {
    final raw = Globals.sharedPreferences.getString(_kSubscriptionFeatures);
    if (raw == null || raw.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  /// Returns true only if the user's current plan explicitly includes
  /// [featureKey]. Paid status alone does not unlock every feature.
  static bool hasFeature(String featureKey) {
    if (ProductUiConfig.hideSubscriptionUi) return true;
    if (_isB2cActive) {
      if (_featureEnabled(
          _readFeatureMap(_kSubscriptionFeatures), featureKey)) {
        return true;
      }
    }
    if (_isB2bActive) {
      if (_featureEnabled(
          _readFeatureMap(_kB2bSubscriptionFeatures), featureKey)) {
        return true;
      }
    }
    return false;
  }

  static bool get _isB2cActive {
    final has = Globals.sharedPreferences.getBool(_kHasSubscription) ?? false;
    if (!has) return false;
    return _isEntitlementActive(
        Globals.sharedPreferences.getString(_kPlanExpiresAt));
  }

  static bool get _isB2bActive {
    final has =
        Globals.sharedPreferences.getBool(_kB2bHasSubscription) ?? false;
    if (!has) return false;
    return _isEntitlementActive(
        Globals.sharedPreferences.getString(_kB2bPlanExpiresAt));
  }

  static bool _isEntitlementActive(String? expiresAt) {
    if (expiresAt == null || expiresAt.trim().isEmpty) return true;
    final raw = expiresAt.trim();

    // Backend commonly sends YYYY-MM-DD for subscription end_date.
    // Treat it as active through the end of that calendar date.
    final isDateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw);
    if (isDateOnly) {
      final parsedDate = DateTime.tryParse(raw);
      if (parsedDate == null) return true;
      final endOfDay = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        23,
        59,
        59,
        999,
      );
      return !DateTime.now().isAfter(endOfDay);
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return true;
    final nowUtc = DateTime.now().toUtc();
    final expiryUtc = parsed.toUtc();
    return expiryUtc.isAfter(nowUtc) || expiryUtc.isAtSameMomentAs(nowUtc);
  }

  static DateTime? parseSubscriptionExpiry({
    required String? endDate,
    String? endTime,
    String? expiresAtUtc,
  }) {
    final utcRaw = expiresAtUtc?.trim();
    if (utcRaw != null && utcRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(utcRaw);
      if (parsed != null) {
        return parsed.toLocal();
      }
    }

    final rawDate = endDate?.trim();
    if (rawDate == null || rawDate.isEmpty) return null;

    final parsedDate = DateTime.tryParse(rawDate);
    if (parsedDate == null) return null;

    final timeParts = _parseTimeParts(endTime);
    return DateTime(
      parsedDate.year,
      parsedDate.month,
      parsedDate.day,
      timeParts?.hour ?? _legacyExpiryHour,
      timeParts?.minute ?? _legacyExpiryMinute,
      timeParts?.second ?? _legacyExpirySecond,
    );
  }

  static String? composeSubscriptionExpiryString({
    required String? endDate,
    String? endTime,
    String? expiresAtUtc,
  }) {
    final utcRaw = expiresAtUtc?.trim();
    if (utcRaw != null && utcRaw.isNotEmpty) {
      return utcRaw;
    }

    final expiry = parseSubscriptionExpiry(
      endDate: endDate,
      endTime: endTime,
    );
    if (expiry != null) return expiry.toIso8601String();

    final rawDate = endDate?.trim();
    if (rawDate == null || rawDate.isEmpty) return null;
    return rawDate;
  }

  static ({int hour, int minute, int second})? _parseTimeParts(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;

    final parts = value.split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    final second =
        parts.length > 2 ? int.tryParse(parts[2].split('.').first) : 0;

    if (hour == null ||
        minute == null ||
        second == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59 ||
        second < 0 ||
        second > 59) {
      return null;
    }

    return (hour: hour, minute: minute, second: second);
  }

  static Map<String, dynamic> _readFeatureMap(String key) {
    final raw = Globals.sharedPreferences.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static bool _featureEnabled(
      Map<String, dynamic> featureMap, String featureKey) {
    if (featureMap.isEmpty) return false;
    final raw = featureMap[featureKey];
    if (raw is bool) return raw;
    if (raw is num) return raw > 0;
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      return normalized == 'true' || normalized == '1' || normalized == 'yes';
    }
    return false;
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }
}
