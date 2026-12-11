import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../../widgets/drawer/controllers/drawer_controller.dart';
import '../services/user_profile_service.dart';
import '../utils/profile_vitals_calculator.dart';

class UserProfileController extends GetxController {
  UserProfileController({required this.service});

  final UserProfileService service;

  final Rxn<Map<String, dynamic>> userData = Rxn<Map<String, dynamic>>();
  final RxBool isLoading = true.obs;
  final RxnString errorMessage = RxnString(null);

  static String _cacheKeyForLookup(String lookup) =>
      'user_profile_cache_v1_${lookup.trim()}';

  Future<void> fetchUser() async {
    errorMessage.value = null;
    try {
      final userEmail = Globals.sharedPreferences.getString('email') ??
          Globals.sharedPreferences.getString('user_id') ??
          Globals.sharedPreferences.getString('userId');
      if (userEmail == null || userEmail.isEmpty) {
        errorMessage.value = 'User email not found. Please log in again.';
        userData.value = null;
        return;
      }

      final cachedRaw =
          Globals.sharedPreferences.getString(_cacheKeyForLookup(userEmail));
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          final map = Map<String, dynamic>.from(
            jsonDecode(cachedRaw) as Map<dynamic, dynamic>,
          );
          final merged = ProfileVitalsCalculator.enrichMap(
            _mergeMissingProfileFields(
              map,
              _profileFromPrefs(userEmail),
            ),
          );
          userData.value = merged;
          // ignore: unawaited_futures
          _persistProfilePrefs(merged);
          // ignore: unawaited_futures
          _fetchUserFromNetwork(userEmail, hadCache: true);
          return;
        } catch (_) {}
      }

      final synthetic = _profileFromPrefs(userEmail);
      if (synthetic.isNotEmpty) {
        final merged = ProfileVitalsCalculator.enrichMap(synthetic);
        userData.value = merged;
        // ignore: unawaited_futures
        _persistProfilePrefs(merged);
      }
      // ignore: unawaited_futures
      _fetchUserFromNetwork(userEmail, hadCache: synthetic.isNotEmpty);
    } catch (e) {
      debugPrint('[UserProfileController] local profile load failed: $e');
      errorMessage.value = userData.value == null
          ? 'Failed to load local profile data. Please try again.'
          : null;
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, dynamic> _profileFromPrefs(String email) {
    final p = Globals.sharedPreferences;
    final map = <String, dynamic>{'user_id': email, 'email': email};

    void putIf(String key, Object? v) {
      if (v == null) return;
      if (v is String && v.trim().isEmpty) return;
      map[key] = v;
    }

    putIf('username', p.getString('username') ?? p.getString('full_name'));
    putIf('full_name', p.getString('full_name') ?? p.getString('username'));
    putIf('phone_number', p.getString('mobile_number'));
    putIf('gender', p.getString('gender'));
    putIf('dob', p.getString('dob'));
    putIf('body_shape', p.getString('selectedShape'));
    putIf('preferred_workout_time', p.getString('preferred_workout_time'));

    final h = p.getDouble('height');
    if (h != null && h > 0) map['height'] = h;
    final w = p.getDouble('weight');
    if (w != null && w > 0) map['weight'] = w;
    final bmi = p.getDouble('bmi');
    if (bmi != null && bmi > 0) map['BMI'] = bmi;
    final bmr = p.getDouble('bmr');
    if (bmr != null && bmr > 0) map['BMR'] = bmr;

    return map;
  }

  Future<void> _fetchUserFromNetwork(
    String userEmail, {
    required bool hadCache,
  }) async {
    try {
      final res = await service.getUserByEmail(userEmail);
      if (res['status'] == 'success' && res['user'] != null) {
        final u = ProfileVitalsCalculator.enrichMap(
          Map<String, dynamic>.from(res['user'] as Map),
        );
        userData.value = u;
        errorMessage.value = null;
        await _persistProfilePrefs(u);
        try {
          await Globals.sharedPreferences.setString(
            _cacheKeyForLookup(userEmail),
            jsonEncode(u),
          );
        } catch (_) {}
      } else if (!hadCache && userData.value == null) {
        errorMessage.value =
            res['message']?.toString() ?? 'Failed to load user data.';
      }
    } catch (e) {
      debugPrint('[UserProfileController] background refresh failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, dynamic> _mergeMissingProfileFields(
    Map<String, dynamic> base,
    Map<String, dynamic> fallback,
  ) {
    final merged = Map<String, dynamic>.from(base);
    for (final entry in fallback.entries) {
      final existing = merged[entry.key];
      final missing = existing == null ||
          (existing is String && existing.trim().isEmpty) ||
          (existing is num && existing == 0);
      if (missing) merged[entry.key] = entry.value;
    }
    return merged;
  }

  Future<void> _persistProfilePrefs(Map<String, dynamic> user) async {
    String pick(String key) => user[key]?.toString().trim() ?? '';
    double? asDouble(String key) {
      final value = user[key];
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '');
    }

    final prefs = Globals.sharedPreferences;
    final username = pick('username');
    final fullName = pick('full_name');
    final phone = pick('phone_number');
    final gender = pick('gender');
    final dob = pick('dob');
    final bodyShape = pick('body_shape');

    if (username.isNotEmpty) await prefs.setString('username', username);
    if (fullName.isNotEmpty) await prefs.setString('full_name', fullName);
    if (phone.isNotEmpty) await prefs.setString('mobile_number', phone);
    if (gender.isNotEmpty) await prefs.setString('gender', gender);
    if (dob.isNotEmpty) await prefs.setString('dob', dob);
    if (bodyShape.isNotEmpty) await prefs.setString('selectedShape', bodyShape);

    final age = int.tryParse(pick('age'));
    if (age != null && age > 0) await prefs.setInt('age', age);

    final height = asDouble('height');
    if (height != null && height > 0) await prefs.setDouble('height', height);

    final weight = asDouble('weight');
    if (weight != null && weight > 0) await prefs.setDouble('weight', weight);

    final bmi = asDouble('BMI');
    if (bmi != null && bmi > 0) await prefs.setDouble('bmi', bmi);

    final bmr = asDouble('BMR');
    if (bmr != null && bmr > 0) await prefs.setDouble('bmr', bmr);
  }

  Future<Map<String, dynamic>> updateUserProfile(
    Map<String, dynamic> changes,
  ) async {
    const allowed = <String>{
      'username',
      'phone_number',
      'gender',
      'age',
      'dob',
      'height',
      'weight',
      'BMI',
      'BMR',
      'body_shape',
    };
    final filtered = <String, dynamic>{};
    for (final e in changes.entries) {
      if (allowed.contains(e.key)) filtered[e.key] = e.value;
    }
    if (filtered.isEmpty) {
      return {'status': 'error', 'error': 'No editable fields provided'};
    }

    final uid = userData.value?['user_id']?.toString();
    if (uid == null || uid.isEmpty) {
      return {'status': 'error', 'error': 'Missing user id'};
    }

    final res = await service.patchUserProfile(userId: uid, changes: filtered);

    if (res['status'] == 'success' && userData.value != null) {
      userData.value = {...userData.value!, ...filtered};
      userData.refresh();
      await _persistProfilePrefs(userData.value!);

      final lookup = Globals.sharedPreferences.getString('email') ??
          Globals.sharedPreferences.getString('user_id');
      if (lookup != null && lookup.isNotEmpty) {
        try {
          await Globals.sharedPreferences.setString(
            _cacheKeyForLookup(lookup),
            jsonEncode(userData.value!),
          );
        } catch (_) {}
      }

      if (filtered.containsKey('gender')) {
        await Globals.sharedPreferences
            .setString('gender', filtered['gender'].toString());
        if (Get.isRegistered<DrawerControllerX>()) {
          await Get.find<DrawerControllerX>()
              .updateGender(filtered['gender'].toString());
        }
      }
    }
    return res;
  }

  String formatDob(String? dobString) {
    if (dobString == null || dobString.trim().isEmpty) return 'Not provided';
    final s = dobString.trim();
    try {
      final dt = DateTime.parse(s);
      return '${_monthName(dt.month)} ${dt.day}, ${dt.year}';
    } catch (_) {}
    return dobString;
  }

  String _monthName(int m) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[m - 1];
  }
}