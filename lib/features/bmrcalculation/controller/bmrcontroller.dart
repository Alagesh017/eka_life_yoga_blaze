// ignore_for_file: use_build_context_synchronously
import 'dart:convert';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../widgets/feedback/eka_toast.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_progress.dart';
import '../model/bmr_model.dart';
import '../service/api_service.dart';

class BMRController extends GetxController {
  final BMRModel model = BMRModel();
  final isStartButtonEnabled = false.obs;
  final isLoading = false.obs;

  final selectedAge = 0.obs;
  final selectedDateOfBirth = Rx<DateTime?>(null);

  double _heightValue = 0;
  double _weightValue = 0;
  int _gender = 0;
  bool _applied = false;

  @override
  void onInit() {
    super.onInit();
    isStartButtonEnabled.value = false;
    ever<DateTime?>(selectedDateOfBirth, (_) {
      if (selectedDateOfBirth.value != null) {
        _calculateAgeFromDOB(selectedDateOfBirth.value!);
        _calculateBMRBasedOnDOB();
      } else {
        selectedAge.value = 0;
        model.bmr.value = 0.0;
        isStartButtonEnabled.value = false;
      }
    });
  }

  void setInputsOnce({
    required double heightCm,
    required double weightKg,
    required int genderVal,
  }) {
    syncInputsFromProgress(
      heightCm: heightCm,
      weightKg: weightKg,
      genderVal: genderVal,
    );
  }

  void syncInputsFromProgress({
    double? heightCm,
    double? weightKg,
    int? genderVal,
  }) {
    _heightValue = heightCm ?? ProfileCompletionProgress.heightCm();
    _weightValue = weightKg ?? ProfileCompletionProgress.weightKg();
    _gender = genderVal ?? ProfileCompletionProgress.genderIndex();
    _applied = true;
    _restoreDobFromPrefs();
    if (selectedDateOfBirth.value != null) {
      _calculateAgeFromDOB(selectedDateOfBirth.value!);
      _calculateBMRBasedOnDOB();
    }
  }

  void _restoreDobFromPrefs() {
    final raw = Globals.sharedPreferences.getString('profile_dob_iso');
    if (raw == null || raw.isEmpty) return;
    try {
      selectedDateOfBirth.value = DateTime.parse(raw);
    } catch (_) {}
  }

  void reset() {
    _applied = false;
    _heightValue = 0;
    _weightValue = 0;
    _gender = 0;
    selectedDateOfBirth.value = null;
    selectedAge.value = 0;
    model.bmr.value = 0.0;
    isStartButtonEnabled.value = false;
  }

  void onDateOfBirthSelected(DateTime dob) {
    selectedDateOfBirth.value = dob;
    Globals.sharedPreferences.setString(
      'profile_dob_iso',
      DateFormat('yyyy-MM-dd').format(dob),
    );
  }

  void _calculateAgeFromDOB(DateTime dob) {
    final today = DateTime.now();
    int age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    selectedAge.value = age;
  }

  void _calculateBMRBasedOnDOB() {
    if (selectedAge.value >= 1 && _applied) {
      model.calculateBMR(
          _heightValue, _weightValue, _gender, selectedAge.value);
      isStartButtonEnabled.value =
          model.bmr.value > 0 && selectedAge.value >= 1;
    } else {
      model.bmr.value = 0.0;
      isStartButtonEnabled.value = false;
    }
  }

  List<String> _readDayListStrings() {
    final strList =
        Globals.sharedPreferences.getStringList('day_list') ?? const [];
    List<int> ints = strList
        .map((s) => int.tryParse(s) ?? -1)
        .where((e) => e >= 1 && e <= 7)
        .toList();
    if (ints.isEmpty) {
      final jsonStr = Globals.sharedPreferences.getString('day_list_json');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        try {
          final decoded = jsonDecode(jsonStr);
          if (decoded is List) {
            ints = decoded
                .map((e) {
                  if (e is int) return e;
                  if (e is num) return e.toInt();
                  if (e is String) return int.tryParse(e) ?? -1;
                  return -1;
                })
                .where((e) => e >= 1 && e <= 7)
                .toList();
          }
        } catch (_) {}
      }
    }
    return ints.map((e) => e.toString()).toList();
  }

  Future<void> _writeDayListMirrors(List<String> days) async {
    await Globals.sharedPreferences.setStringList('day_list', days);
    final ints = days
        .map((s) => int.tryParse(s) ?? -1)
        .where((e) => e >= 1 && e <= 7)
        .toList();
    await Globals.sharedPreferences
        .setString('day_list_json', jsonEncode(ints));
  }

  int _readSelectedRoutineId() {
    return Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id') ??
        0;
  }

  Future<void> _showWelcomeDialogAndGoHome(
    BuildContext context, {
    required String displayName,
  }) async {
    final confetti = ConfettiController(duration: const Duration(seconds: 2));
    confetti.play(); // start once on open

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogSurface =
        isDark ? const Color(0xFF1A1A1A) : AppColors.scaffoldLight;
    final bodyColor =
        isDark ? AppColors.white : AppColors.textOnLight;
    final mutedColor = isDark
        ? AppColors.white.withValues(alpha: 0.72)
        : AppColors.textBody;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.black.withValues(alpha: 0.78),
      builder: (ctx) => Dialog(
        backgroundColor: dialogSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark
                ? AppColors.white.withValues(alpha: 0.12)
                : AppColors.black.withValues(alpha: 0.08),
          ),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: -12,
                child: ConfettiWidget(
                  confettiController: confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  emissionFrequency: 0.06,
                  numberOfParticles: 40,
                  maxBlastForce: 35,
                  minBlastForce: 12,
                  gravity: 0.25,
                  colors: const [
                    AppColors.teal500,
                    AppColors.teal300,
                    AppColors.teal700,
                    AppColors.white,
                    AppColors.teal400,
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.teal700, AppColors.teal500],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.verified_rounded,
                            color: AppColors.white, size: 34),
                        const SizedBox(height: 10),
                        Text(
                          'Welcome to Eka Life Yoga!',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: GoogleFonts.poppins(
                            color: AppColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                    child: Text(
                      'Great to have you here, $displayName.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: bodyColor,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(
                      'You’re all set — tap OK to continue to your home screen.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        height: 1.45,
                        color: mutedColor,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          ProfileCompletionNavigation.completeToHome();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'OK',
                          style: GoogleFonts.poppins(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    // Extra safety if a system back closes the dialog unexpectedly
    if (confetti.state == ConfettiControllerState.playing) {
      confetti.stop(clearAllParticles: true);
    }
    confetti.dispose();
  }

  Future<void> submitBMRData({
    required BMRService service,
    required BuildContext context,
  }) async {
    if (!isStartButtonEnabled.value || !_applied) {
      EkaToast.show(
        context,
        message: "Please select your Date of Birth to calculate BMR.",
        type: EkaToastType.warning,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    if (selectedAge.value < 1) {
      EkaToast.show(
        context,
        message: "Age must be at least 1 year to calculate BMR.",
        type: EkaToastType.warning,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    syncInputsFromProgress();

    isLoading.value = true;

    // Use runWithSuppression helper to ensure suppression flag is
    // always cleared even if the flow throws or returns early.
    TokenStorage? tokensMaybe;
    try {
      tokensMaybe = Get.find<TokenStorage>();
    } catch (_) {
      tokensMaybe = null;
    }

    try {
      if (tokensMaybe != null) {
        final tokenStore = tokensMaybe; // capture non-nullable local reference
        await tokenStore.runWithSuppression(() async {
          final resolved = _resolveSubmitProfileFields();
          if (!resolved.isValid) {
            EkaToast.show(
              context,
              message: resolved.errorMessage ??
                  "Missing user details. Please log in again.",
              type: EkaToastType.error,
              duration: const Duration(seconds: 3),
            );
            return;
          }

          final email = resolved.userId;
          final password = resolved.password;
          final username = resolved.username;
          final phoneNumber =
              Globals.sharedPreferences.getString('mobile_number');
          final referralCode =
              Globals.sharedPreferences.getString('referral_code');
          final bmi = resolved.bmi;
          final selectedShape = resolved.bodyShape;

          // DEBUG: Log all input values
          debugPrint(
              '\n========== BMRController.submitBMRData DEBUG START ==========');
          debugPrint('SharedPrefs: email=$email');
          debugPrint('SharedPrefs: password=[redacted]');
          debugPrint('SharedPrefs: username=$username');
          debugPrint('SharedPrefs: phone_number=$phoneNumber');
          debugPrint('SharedPrefs: referral_code=$referralCode');
          debugPrint('SharedPrefs: bmi=$bmi');
          debugPrint('SharedPrefs: selectedShape=$selectedShape');
          debugPrint('Controller: _heightValue=$_heightValue');
          debugPrint('Controller: _weightValue=$_weightValue');
          debugPrint('Controller: _gender=$_gender');
          debugPrint('Controller: selectedAge=${selectedAge.value}');
          debugPrint(
              'Controller: selectedDateOfBirth=${selectedDateOfBirth.value}');
          debugPrint(
              '========== BMRController.submitBMRData DEBUG END ==========\n');

          final dayListStrings = _readDayListStrings();
          await _writeDayListMirrors(dayListStrings);
          final selectedRoutineId = _readSelectedRoutineId();

          final genderText = _gender == 1 ? "Male" : "Female";
          String? dobString;
          if (selectedDateOfBirth.value != null) {
            dobString =
                DateFormat('yyyy-MM-dd').format(selectedDateOfBirth.value!);
          }

          // Include apple_id or google_id if available (for social sign-in users)
          // This helps backend find/update user entry in database
          final appleId = Globals.sharedPreferences.getString('apple_id');
          final googleId = Globals.sharedPreferences.getString('google_id');
          final preferredWorkoutTime =
              Globals.sharedPreferences.getString('preferred_workout_time');

          final Map<String, dynamic> requestData = {
            'user_id': email,
            'username': username,
            'password': password,
            'phone_number': phoneNumber,
            'referral_code': referralCode,
            'gender': genderText,
            'age': selectedAge.value,
            'height': _heightValue,
            'weight': _weightValue,
            'BMI': bmi.toStringAsFixed(1),
            'BMR': model.bmr.value.toStringAsFixed(1),
            'body_shape': selectedShape,
            'status': "active",
            'institution': "",
            if (dobString != null) 'dob': dobString,
            if (dayListStrings.isNotEmpty) 'days_ids': dayListStrings,
            if (selectedRoutineId > 0) 'selected_routine_id': selectedRoutineId,
            if (appleId != null && appleId.isNotEmpty) 'apple_id': appleId,
            if (googleId != null && googleId.isNotEmpty) 'google_id': googleId,
            if (preferredWorkoutTime != null && preferredWorkoutTime.isNotEmpty)
              'preferred_workout_time': preferredWorkoutTime,
          };

          // DEBUG: Log request data before sending
          debugPrint('\n========== REQUEST DATA TO BACKEND ==========');
          debugPrint('Request: ${requestData.toString()}');
          debugPrint('==========================================\n');

          final res = await service.submitBMR(
            requestData: requestData,
            protected: false,
          );

          // DEBUG: Log response from backend
          debugPrint('\n========== BACKEND RESPONSE ==========');
          debugPrint('Response: ${res.toString()}');
          debugPrint('======================================\n');

          // Validate response before navigating
          if (res['status'] != 'success') {
            final err = res['error'] ?? res['message'] ?? 'Registration failed';
            EkaToast.show(
              context,
              message: err.toString(),
              type: EkaToastType.error,
              duration: const Duration(seconds: 3),
            );
            return;
          }

          // Mark that user has completed first-time flow
          try {
            Globals.sharedPreferences.setBool('first_time_user', false);
            // Ensure router considers user logged in (defensive):
            Globals.sharedPreferences.setBool('isLoggedIn', true);
            await Globals.sharedPreferences.setString('gender', genderText);
            await _persistProfileSnapshot(requestData);
            debugPrint(
                'BMRController: set first_time_user=false and isLoggedIn=true');
          } catch (_) {}

          // Persist display name so the drawer doesn't fall back to "Guest".
          // Prefer the backend-echoed values; fall back to what the user
          // typed during basic-details (already in `username` local var).
          await _persistDisplayNameAndRefreshDrawer(res, fallback: username);

          // Ensure tokens are persisted before routing to home. If tokens
          // are not present, give a short moment for the service to save them.
          try {
            var has = await tokenStore.hasTokens();
            if (!has) {
              // wait a bit longer for tokens to be saved by the service
              await Future.delayed(const Duration(milliseconds: 900));
              has = await tokenStore.hasTokens();
            }
          } catch (e) {
            debugPrint('BMRController: token check error: $e');
          }

          // On success: welcome popup → go home
          await _showWelcomeDialogAndGoHome(context, displayName: username);
        });
      } else {
        // Fallback: no TokenStorage found — run without suppression
        debugPrint(
            'BMRController: TokenStorage not found, running without suppression');
        final resolved = _resolveSubmitProfileFields();
        if (!resolved.isValid) {
          EkaToast.show(
            context,
            message: resolved.errorMessage ??
                "Missing user details. Please log in again.",
            type: EkaToastType.error,
            duration: const Duration(seconds: 3),
          );
          return;
        }

        final email = resolved.userId;
        final password = resolved.password;
        final username = resolved.username;
        final phoneNumber =
            Globals.sharedPreferences.getString('mobile_number');
        final referralCode =
            Globals.sharedPreferences.getString('referral_code');
        final bmi = resolved.bmi;
        final selectedShape = resolved.bodyShape;

        // DEBUG: Log all input values (fallback path)
        debugPrint(
            '\n========== BMRController FALLBACK PATH DEBUG START ==========');
        debugPrint('SharedPrefs: email=$email');
        debugPrint('SharedPrefs: password=[redacted]');
        debugPrint('SharedPrefs: username=$username');
        debugPrint('SharedPrefs: phone_number=$phoneNumber');
        debugPrint('SharedPrefs: referral_code=$referralCode');
        debugPrint('SharedPrefs: bmi=$bmi');
        debugPrint('SharedPrefs: selectedShape=$selectedShape');
        debugPrint('Controller: _heightValue=$_heightValue');
        debugPrint('Controller: _weightValue=$_weightValue');
        debugPrint('Controller: _gender=$_gender');
        debugPrint('Controller: selectedAge=${selectedAge.value}');
        debugPrint('========== BMRController FALLBACK DEBUG END ==========\n');

        final dayListStrings = _readDayListStrings();
        await _writeDayListMirrors(dayListStrings);
        final selectedRoutineId = _readSelectedRoutineId();

        final genderText = _gender == 1 ? "Male" : "Female";
        String? dobString;
        if (selectedDateOfBirth.value != null) {
          dobString =
              DateFormat('yyyy-MM-dd').format(selectedDateOfBirth.value!);
        }

        // Include apple_id or google_id if available (for social sign-in users)
        // This helps backend find/update user entry in database
        final appleId = Globals.sharedPreferences.getString('apple_id');
        final googleId = Globals.sharedPreferences.getString('google_id');
        final preferredWorkoutTime =
            Globals.sharedPreferences.getString('preferred_workout_time');

        final Map<String, dynamic> requestData = {
          'user_id': email,
          'username': username,
          'password': password,
          'phone_number': phoneNumber,
          'referral_code': referralCode,
          'gender': genderText,
          'age': selectedAge.value,
          'height': _heightValue,
          'weight': _weightValue,
          'BMI': bmi.toStringAsFixed(1),
          'BMR': model.bmr.value.toStringAsFixed(1),
          'body_shape': selectedShape,
          'status': "active",
          'institution': "",
          if (dobString != null) 'dob': dobString,
          if (dayListStrings.isNotEmpty) 'days_ids': dayListStrings,
          if (selectedRoutineId > 0) 'selected_routine_id': selectedRoutineId,
          if (appleId != null && appleId.isNotEmpty) 'apple_id': appleId,
          if (googleId != null && googleId.isNotEmpty) 'google_id': googleId,
          if (preferredWorkoutTime != null && preferredWorkoutTime.isNotEmpty)
            'preferred_workout_time': preferredWorkoutTime,
        };

        debugPrint('\n========== FALLBACK REQUEST DATA TO BACKEND ==========');
        debugPrint('Request: ${requestData.toString()}');
        debugPrint('=====================================================\n');

        final res = await service.submitBMR(
          requestData: requestData,
          protected: false,
        );

        debugPrint(
            'BMRController.submitBMRData (no-tokenstore) -> response: $res');

        debugPrint('\n========== FALLBACK BACKEND RESPONSE ==========');
        debugPrint('Response: ${res.toString()}');
        debugPrint('============================================\n');

        if (res['status'] != 'success') {
          final err = res['error'] ?? res['message'] ?? 'Registration failed';
          EkaToast.show(
            context,
            message: err.toString(),
            type: EkaToastType.error,
            duration: const Duration(seconds: 3),
          );
          return;
        }

        try {
          Globals.sharedPreferences.setBool('first_time_user', false);
          Globals.sharedPreferences.setBool('isLoggedIn', true);
          await Globals.sharedPreferences.setString('gender', genderText);
          await _persistProfileSnapshot(requestData);
          debugPrint(
              'BMRController (no-tokenstore): set first_time_user=false and isLoggedIn=true');
        } catch (_) {}

        await _persistDisplayNameAndRefreshDrawer(res, fallback: username);
        await _showWelcomeDialogAndGoHome(context, displayName: username);
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Persist `username`/`full_name` to SharedPreferences using whatever the
  /// backend echoed back. If those fields are missing, fall back to what the
  /// user already typed (`fallback` — typically the SharedPreferences
  /// `full_name` set by basic-details). Then resync the drawer so its
  /// `username.obs` doesn't keep showing the default 'Guest'.
  Future<void> _persistDisplayNameAndRefreshDrawer(
    Map<String, dynamic> res, {
    String? fallback,
  }) async {
    String pick(dynamic v) {
      final s = v?.toString().trim() ?? '';
      return s.isNotEmpty ? s : '';
    }

    final fb = (fallback ?? '').trim();
    final usernameValue = pick(res['username']).isNotEmpty
        ? pick(res['username'])
        : (pick(res['full_name']).isNotEmpty ? pick(res['full_name']) : fb);
    final fullNameValue = pick(res['full_name']).isNotEmpty
        ? pick(res['full_name'])
        : (pick(res['username']).isNotEmpty ? pick(res['username']) : fb);

    try {
      if (usernameValue.isNotEmpty) {
        await Globals.sharedPreferences.setString('username', usernameValue);
      }
      if (fullNameValue.isNotEmpty) {
        await Globals.sharedPreferences.setString('full_name', fullNameValue);
      }
    } catch (e) {
      debugPrint('BMRController: failed to persist display name: $e');
    }

  }

  _BmrSubmitProfileFields _resolveSubmitProfileFields() {
    final prefs = Globals.sharedPreferences;
    final userId = (prefs.getString('email') ??
            prefs.getString('user_id') ??
            prefs.getString('userId') ??
            '')
        .trim();

    var username = (prefs.getString('full_name') ??
            prefs.getString('username') ??
            '')
        .trim();
    if (username.isEmpty && userId.isNotEmpty) {
      username = userId.contains('@') ? userId.split('@').first : userId;
    }
    if (username.isEmpty) {
      username = 'User';
    }

    final password = prefs.getString('password') ?? '';
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final googleId = prefs.getString('google_id');
    final appleId = prefs.getString('apple_id');
    final hasSocial = (googleId != null && googleId.isNotEmpty) ||
        (appleId != null && appleId.isNotEmpty);

    var bodyShape = (prefs.getString('selectedShape') ??
            prefs.getString('body_shape') ??
            '')
        .trim();

    double? bmi = prefs.getDouble('bmi') ?? prefs.getDouble('BMI');
    if ((bmi == null || bmi <= 0) && _heightValue > 0 && _weightValue > 0) {
      final hM = _heightValue / 100.0;
      bmi = _weightValue / (hM * hM);
    }

    String? errorMessage;
    if (userId.isEmpty) {
      errorMessage = 'Could not find your account. Please log in again.';
    } else if (bodyShape.isEmpty) {
      errorMessage =
          'Please complete body shape in the profile steps, then try again.';
    } else if (bmi == null || bmi <= 0) {
      errorMessage =
          'Please complete height and weight in the profile steps, then try again.';
    } else if (!isLoggedIn && password.isEmpty && !hasSocial) {
      errorMessage = 'Session expired. Please log in again.';
    }

    return _BmrSubmitProfileFields(
      userId: userId,
      username: username,
      password: password,
      bmi: bmi ?? 0,
      bodyShape: bodyShape,
      errorMessage: errorMessage,
    );
  }

  Future<void> _persistProfileSnapshot(Map<String, dynamic> requestData) async {
    String pick(String key) => requestData[key]?.toString().trim() ?? '';
    double? asDouble(String key) {
      final value = requestData[key];
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '');
    }

    final prefs = Globals.sharedPreferences;
    final username = pick('username');
    final phone = pick('phone_number');
    final gender = pick('gender');
    final dob = pick('dob');
    final bodyShape = pick('body_shape');

    if (username.isNotEmpty) {
      await prefs.setString('username', username);
      await prefs.setString('full_name', username);
    }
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
}

class _BmrSubmitProfileFields {
  const _BmrSubmitProfileFields({
    required this.userId,
    required this.username,
    required this.password,
    required this.bmi,
    required this.bodyShape,
    this.errorMessage,
  });

  final String userId;
  final String username;
  final String password;
  final double bmi;
  final String bodyShape;
  final String? errorMessage;

  bool get isValid => errorMessage == null && userId.isNotEmpty;
}
