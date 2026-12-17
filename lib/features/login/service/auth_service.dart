// ignore_for_file: use_build_context_synchronously
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../widgets/feedback/eka_toast.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/auth/token_refresh_starter.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/org/org_membership_prefs.dart';
import '../../../app/core/config/env_config.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../core/theme/app_colors.dart';
import '../../../app/core/services/logged_in_access_permissions.dart';
import '../../../features/profile_completion/profile_completion_status.dart';
import '../../../features/subscription/controller/subscription_controller.dart';
import '../../../features/subscription/controller/pro_approval_controller.dart';

class AuthService extends GetxService {
  final APIClient _apiClient;
  final TokenStorage _tokens;

  AuthService(this._apiClient, this._tokens);

  // ---- token helpers ----
  String? _accessOf(Map<String, dynamic> r) =>
      r['access_token'] ?? r['access'] ?? r['token'];
  String? _refreshOf(Map<String, dynamic> r) =>
      r['refresh_token'] ?? r['refresh'];
  String? _trainerAccessOf(Map<String, dynamic> r) =>
      r['access_token'] ?? r['access'] ?? r['token'];

  Future<void> _persistTokens(Map<String, dynamic> r) async {
    final a = _accessOf(r);
    final b = _refreshOf(r);
    if (a != null && a.isNotEmpty && b != null && b.isNotEmpty) {
      await _tokens.save(access: a, refresh: b);

      // Start proactive token refresh service after successful login
      TokenRefreshStarter.startTokenRefreshService();
    }
  }

  Future<void> _persistTrainerTokens(Map<String, dynamic> r) async {
    final access = _trainerAccessOf(r);
    final refresh = _refreshOf(r);
    if (access != null && access.isNotEmpty) {
      await Globals.sharedPreferences.setString('trainer_access_token', access);
    }
    if (refresh != null && refresh.isNotEmpty) {
      await Globals.sharedPreferences
          .setString('trainer_refresh_token', refresh);
    }
  }

  /// Tell the drawer to re-read user info from SharedPreferences.
  /// The drawer is registered as `lazyPut(..., fenix: true)`, so its
  /// `username.obs` (default 'Guest') only refreshes when onInit runs or
  /// reloadUserData() is called. Without this, after logout → login the
  /// drawer keeps showing 'Guest' because nobody resyncs the observable.
  Future<void> _refreshDrawerUserData() async {}

  Future<void> _syncSubscriptionQuietly() async {
    try {
      await SubscriptionController.sync();
    } catch (_) {}
  }

  /// Drop previous user's org/subscription cache before applying a new session.
  Future<void> _prepareSessionForNewUser() async {
    await SubscriptionController.clearSessionSubscriptionAndOrgCache();
  }

  void _runPostLoginSyncs(Map<String, dynamic> response) {
    unawaited(Future<void>(() async {
      await _syncSubscriptionQuietly();
      await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
      SubscriptionController.notifyOrgPlanBadgeChanged();
      await _persistProApproval(response);
      LoggedInAccessPermissions.markPendingAfterLogin();
    }));
  }

  /// Persist the `pro_approval_required` flag from any login/register
  /// response so the home screen can show the popup on first paint.
  Future<void> _persistProApproval(Map<String, dynamic>? response) async {
    if (response == null) return;
    try {
      if (Get.isRegistered<ProApprovalController>()) {
        await Get.find<ProApprovalController>()
            .markPendingFromAuthResponse(response);
      }
    } catch (_) {
      // Fail silent — the flag is also re-fetched from /my-plan on launch.
    }
  }

  /// Detect Google's "Token used too early" clock-skew error from a Dio
  /// failure. Returns the skew in seconds (>= 0) when present, else null.
  int? _googleClockSkewSeconds(DioException e) {
    try {
      final data = e.response?.data;
      final raw = (data is Map ? data['error']?.toString() : null) ??
          data?.toString() ??
          '';
      final m =
          RegExp(r'Token used too early,\s*(\d+)\s*<\s*(\d+)').firstMatch(raw);
      if (m == null) return null;
      final serverNow = int.tryParse(m.group(1) ?? '');
      final tokenIat = int.tryParse(m.group(2) ?? '');
      if (serverNow == null || tokenIat == null) return null;
      final skew = tokenIat - serverNow;
      return skew > 0 ? skew : 0;
    } catch (_) {
      return null;
    }
  }

  // ---- device helpers ----
  Future<Map<String, String>> _getDeviceDetails() async {
    final info = DeviceInfoPlugin();
    String model = 'Unknown';
    String os = 'Unknown';
    try {
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        model = a.model;
        os = 'Android ${a.version.release}';
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        model = i.utsname.machine;
        os = 'iOS ${i.systemVersion}';
      }
    } catch (_) {
      // Leave defaults if device info fails
    }
    return {'device_model': model, 'device_os': os};
  }

  Future<String?> _getAppVersion() async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      return pkg.version; // e.g., "1.4.2"
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _withDevicePayload(
    Map<String, dynamic> base,
  ) async {
    final deviceId = await _tokens.getOrCreateDeviceId();
    final details = await _getDeviceDetails();
    final appVersion = await _getAppVersion();
    return {
      ...base,
      'device_id': deviceId,
      ...details,
      if (appVersion != null) 'app_version': appVersion,
    };
  }

  // ---- email/password login ----
  Future<bool> login(
    String userId,
    String password,
    BuildContext context, {
    bool showErrors = true,
  }) async {
    try {
      final payloadBase = {'user_id': userId, 'password': password};
      final payload = await _withDevicePayload(payloadBase);

      final requestObject = RequestObject(
        uri: URIConstants.login,
        payload: payload,
      );

      // Debug: print the full URL and payload so we can diagnose 404s
      try {
        debugPrint(
            "AuthService.login -> POST ${EnvConfig.baseUrl}${requestObject.getPath()} payload: ${requestObject.payload}");
      } catch (_) {}

      final response = await _apiClient.post(requestObject);
      debugPrint("Server response received for /login");

      if (response['status'] == 'success') {
        await _persistTokens(response);
        await _prepareSessionForNewUser();

        await Globals.sharedPreferences.setString('user_id', userId);
        await Globals.sharedPreferences.setString('email', userId);
        await Globals.sharedPreferences.setString('password', password);
        await Globals.sharedPreferences
            .setString('username', response['username'] ?? '');
        await Globals.sharedPreferences.setString(
            'full_name', response['full_name'] ?? response['username'] ?? '');
        await Globals.sharedPreferences.setBool('isLoggedIn', true);
        await Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);
        await _persistProfileFlagsFromLogin(response);

        final workoutTime = response['preferred_workout_time'];
        if (workoutTime != null && workoutTime.toString().isNotEmpty) {
          await Globals.sharedPreferences
              .setString('preferred_workout_time', workoutTime.toString());
        }

        final numWeight = response['weight'];
        final double safeWeight = numWeight is num ? numWeight.toDouble() : 0.0;
        await Globals.sharedPreferences.setDouble('weight', safeWeight);

        await _persistRoutineAndDayList(response);
        await OrgMembershipPrefs.applyFromLogin(response);
        await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
        SubscriptionController.notifyOrgPlanBadgeChanged();
        _runPostLoginSyncs(response);

        EkaToast.show(
          context,
          message:
              "Welcome, ${response['username']}!\nYou have successfully logged in.",
          type: EkaToastType.success,
        );

        return true;
      } else {
        if (showErrors) {
          EkaToast.show(
            context,
            message:
                response['error'] ?? "Invalid credentials. Please try again.",
            type: EkaToastType.error,
          );
        }
        return false;
      }
    } on DioException catch (e) {
      debugPrint("DioException: ${e.response?.data}");

      if (e.response != null) {
        final statusCode = e.response!.statusCode;
        final data = e.response!.data;

        // Handle concurrent login - device already logged in elsewhere
        if (statusCode == 409 &&
            data is Map &&
            data['code'] == 'DEVICE_ALREADY_LOGGED_IN') {
          if (!showErrors) return false;
          final shouldLogout = await _showLogoutOtherDeviceDialog(context);
          if (shouldLogout == true) {
            // User confirmed - retry login with force_logout flag
            return await _loginWithForceLogout(userId, password, context);
          }
          return false;
        }

        final String errorMessage = (data is Map && data['error'] is String)
            ? data['error'] as String
            : "Unexpected error. Please try again.";

        if (statusCode == 403) {
          if (showErrors) {
            EkaToast.show(
              context,
              message: "Your account is deactivated! Please register again.",
              type: EkaToastType.error,
            );
          }
        } else if (statusCode == 401 &&
            errorMessage.toLowerCase().contains('user not verified')) {
          // Dashboard-created members are unverified by default.
          // Route them to OTP flow so they can complete verification
          // and continue with onboarding screens.
          if (showErrors) {
            await Globals.sharedPreferences.setString('email', userId);
            await Globals.sharedPreferences.setString('password', password);
            EkaToast.show(
              context,
              message: "Verify OTP to continue your registration.",
              type: EkaToastType.info,
            );
          }
          return false;
        } else {
          if (showErrors) {
            EkaToast.show(
              context,
              message: errorMessage,
              type: EkaToastType.error,
            );
          }
        }
      } else {
        if (showErrors) {
          EkaToast.show(
            context,
            message:
                "Unable to log in. Please check your internet connection and try again.",
            type: EkaToastType.error,
          );
        }
      }

      return false;
    } catch (e) {
      debugPrint("Unexpected error: $e");

      if (showErrors) {
        EkaToast.show(
          context,
          message: "An unexpected error occurred. Please try again.",
          type: EkaToastType.error,
        );
      }
      return false;
    }
  }

  // ---- trainer login ----
  Future<bool> trainerLogin(
    String email,
    String password,
    BuildContext context, {
    bool showErrors = true,
  }) async {
    try {
      final dio = Dio(BaseOptions(baseUrl: EnvConfig.baseUrl));
      final payload = await _withDevicePayload({
        'email': email,
        'password': password,
      });
      final response = await dio.post(
        URIConstants.trainerLogin,
        data: payload,
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      if (data['status'] != 'success') {
        if (showErrors) {
          EkaToast.show(
            context,
            message: data['error']?.toString() ?? 'Trainer login failed',
            type: EkaToastType.error,
          );
        }
        return false;
      }

      final token = _trainerAccessOf(data)?.toString() ?? '';
      final trainer = data['trainer'] as Map<String, dynamic>? ?? {};
      if (token.isEmpty) {
        if (showErrors) {
          EkaToast.show(
            context,
            message: 'Missing trainer access token',
            type: EkaToastType.error,
          );
        }
        return false;
      }

      await _persistTrainerTokens(data);
      await Globals.sharedPreferences.setBool('isTrainerLoggedIn', true);
      await Globals.sharedPreferences.setBool('isLoggedIn', false);
      await OrgMembershipPrefs.setTrainerMonitorAccess();
      await Globals.sharedPreferences.setString('trainer_email', email);
      await Globals.sharedPreferences
          .setString('trainer_name', trainer['username']?.toString() ?? '');
      await Globals.sharedPreferences
          .setInt('trainer_id', trainer['id'] as int? ?? 0);

      EkaToast.show(
        context,
        message: 'Trainer login successful',
        type: EkaToastType.success,
      );
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 409 &&
          e.response?.data is Map &&
          (e.response?.data as Map)['code'] == 'DEVICE_ALREADY_LOGGED_IN') {
        if (!showErrors) return false;
        final shouldLogout = await _showLogoutOtherDeviceDialog(context);
        if (shouldLogout == true) {
          return _trainerLoginWithForceLogout(email, password, context);
        }
        return false;
      }
      final msg = (e.response?.data is Map &&
              (e.response?.data as Map)['error'] != null)
          ? (e.response?.data as Map)['error'].toString()
          : 'Trainer login failed. Please try again.';
      if (showErrors) {
        EkaToast.show(
          context,
          message: msg,
          type: EkaToastType.error,
        );
      }
      return false;
    } catch (_) {
      if (showErrors) {
        EkaToast.show(
          context,
          message: 'Trainer login failed. Please try again.',
          type: EkaToastType.error,
        );
      }
      return false;
    }
  }

  Future<bool> _trainerLoginWithForceLogout(
    String email,
    String password,
    BuildContext context,
  ) async {
    try {
      final dio = Dio(BaseOptions(baseUrl: EnvConfig.baseUrl));
      final payload = await _withDevicePayload({
        'email': email,
        'password': password,
        'force_logout': true,
      });
      final response = await dio.post(URIConstants.trainerLogin, data: payload);
      final data = Map<String, dynamic>.from(response.data as Map);
      if (data['status'] != 'success') return false;

      final token = _trainerAccessOf(data)?.toString() ?? '';
      final trainer = data['trainer'] as Map<String, dynamic>? ?? {};
      if (token.isEmpty) return false;

      await _persistTrainerTokens(data);
      await Globals.sharedPreferences.setBool('isTrainerLoggedIn', true);
      await Globals.sharedPreferences.setBool('isLoggedIn', false);
      await OrgMembershipPrefs.setTrainerMonitorAccess();
      await Globals.sharedPreferences.setString('trainer_email', email);
      await Globals.sharedPreferences
          .setString('trainer_name', trainer['username']?.toString() ?? '');
      await Globals.sharedPreferences
          .setInt('trainer_id', trainer['id'] as int? ?? 0);
      EkaToast.show(
        context,
        message: 'Trainer login successful',
        type: EkaToastType.success,
      );
      return true;
    } catch (_) {
      EkaToast.show(
        context,
        message: 'Trainer login failed. Please try again.',
        type: EkaToastType.error,
      );
      return false;
    }
  }

  // ---- Google sign-in (login first; register if needed) ----
  Future<bool> googleSignIn(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final loginPayloadBase = {
        'google_id': userData['id'],
        'email': userData['email'],
        'id_token': userData['idToken'], // backend verifies iss/aud/sub/exp
        'username': userData['displayName'] ?? userData['email']?.split('@')[0],
      };
      final loginPayload = await _withDevicePayload(loginPayloadBase);

      final loginRequest = RequestObject(
        uri: URIConstants.googleLogin,
        payload: loginPayload,
      );

      try {
        final loginResponse = await _apiClient.post(loginRequest);
        if (loginResponse['status'] == 'success') {
          // Let the unified handler persist tokens and state
          return await _handleSuccessfulSocialLogin(
              loginResponse, userData['email'], context,
              googleDisplayName: userData['displayName']?.toString());
        }
      } on DioException catch (initialError) {
        // First — handle clock-skew transparently so the user doesn't see
        // a 3-roundtrip "register → fall back → re-login" dance for what is
        // really a server time-sync hiccup.
        DioException e = initialError;
        final initialSkew = _googleClockSkewSeconds(initialError);
        if (initialSkew != null) {
          final waitSeconds = (initialSkew + 2).clamp(2, 15);
          debugPrint(
              'AuthService: Google clock skew detected (${initialSkew}s). '
              'Waiting ${waitSeconds}s before retrying /login/google.');
          await Future.delayed(Duration(seconds: waitSeconds));
          try {
            final retryResponse = await _apiClient.post(loginRequest);
            if (retryResponse['status'] == 'success') {
              return await _handleSuccessfulSocialLogin(
                  retryResponse, userData['email'], context,
                  googleDisplayName: userData['displayName']?.toString());
            }
          } on DioException catch (retryErr) {
            e = retryErr;
          }
        }

        final responseData = e.response?.data?.toString() ?? '';

        // Handle concurrent login for Google sign-in
        if (e.response?.statusCode == 409 &&
            e.response?.data is Map &&
            e.response?.data['code'] == 'DEVICE_ALREADY_LOGGED_IN') {
          final shouldLogout = await _showLogoutOtherDeviceDialog(context);
          if (shouldLogout == true) {
            return await _googleSignInWithForceLogout(userData, context);
          }
          return false;
        }

        if (e.response?.statusCode == 404 ||
            e.response?.statusCode == 400 ||
            e.response?.statusCode == 401 ||
            responseData.contains('not found') ||
            responseData.contains('does not exist') ||
            responseData.contains('UID mismatch') ||
            responseData.contains('Email mismatch') ||
            responseData.contains('User not verified') ||
            responseData.contains('Invalid Google token') ||
            responseData.contains('Please register first')) {
          return await _registerGoogleUser(userData, context);
        } else if (responseData.contains('incomplete profile') ||
            responseData.contains('Please complete your details')) {
          // Store google_id from userData before handling incomplete profile
          // This helps backend find/update user entry in database during profile completion
          if (userData['id'] != null && userData['id'].toString().isNotEmpty) {
            await Globals.sharedPreferences
                .setString('google_id', userData['id'].toString());
          }
          return await _handleIncompleteProfile(e.response?.data, context);
        } else {
          throw e;
        }
      }

      return false;
    } on DioException catch (e) {
      if (e.response != null) {
        final responseData = e.response!.data?.toString() ?? '';

        if (responseData.contains('incomplete profile') ||
            responseData.contains('Please complete your details')) {
          // Store google_id from userData before handling incomplete profile
          if (userData['id'] != null && userData['id'].toString().isNotEmpty) {
            await Globals.sharedPreferences
                .setString('google_id', userData['id'].toString());
          }
          return await _handleIncompleteProfile(e.response?.data, context);
        }

        final errorMessage = e.response!.data['error'] ??
            e.response!.data['message'] ??
            "Unexpected error. Please try again.";

        EkaToast.show(
          context,
          message: errorMessage,
          type: EkaToastType.error,
        );
      } else {
        EkaToast.show(
          context,
          message:
              "Unable to sign in. Please check your internet connection and try again.",
          type: EkaToastType.error,
        );
      }

      return false;
    } catch (e) {
      debugPrint("Unexpected error in Google sign in: $e");
      EkaToast.show(
        context,
        message: "An unexpected error occurred. Please try again.",
        type: EkaToastType.error,
      );
      return false;
    }
  }

  Future<bool> _performGoogleLogin(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final loginPayloadBase = {
        'google_id': userData['id'],
        'email': userData['email'],
        'id_token': userData['idToken'],
        'username': userData['displayName'] ?? userData['email']?.split('@')[0],
      };
      final loginPayload = await _withDevicePayload(loginPayloadBase);

      final loginRequest = RequestObject(
        uri: URIConstants.googleLogin,
        payload: loginPayload,
      );

      final loginResponse = await _apiClient.post(loginRequest);

      if (loginResponse['status'] == 'success') {
        // Let the unified handler persist tokens and state
        return await _handleSuccessfulSocialLogin(
            loginResponse, userData['email'], context,
            googleDisplayName: userData['displayName']?.toString());
      } else {
        EkaToast.show(
          context,
          message: loginResponse['error'] ?? "Login failed.",
          type: EkaToastType.error,
        );
        return false;
      }
    } catch (e) {
      debugPrint("Google Auto-Login error: $e");
      rethrow;
    }
  }

  Future<bool> _registerGoogleUser(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final registerPayload = {
        'email': userData['email'],
        'google_id': userData['id'],
        'username': userData['displayName'] ?? userData['email']?.split('@')[0],
        'id_token': userData['idToken'],
      };

      final registerRequest = RequestObject(
        uri: URIConstants.googleRegister,
        payload: registerPayload,
      );

      try {
        final registerResponse = await _apiClient.post(registerRequest);

        Globals.sharedPreferences.setString('user_id', userData['email'] ?? '');
        Globals.sharedPreferences.setString('email', userData['email'] ?? '');
        Globals.sharedPreferences
            .setString('username', userData['displayName'] ?? '');
        Globals.sharedPreferences
            .setString('full_name', userData['displayName'] ?? '');

        await _persistRoutineAndDayList(registerResponse);

        // Check for user_exists FIRST (before checking success message)
        // This handles the case where account was deleted and user is re-registering
        if (registerResponse['user_exists'] == true) {
          final heightPresent = registerResponse['height_present'] == true;
          debugPrint(
              'Google registration: User exists - height_present: $heightPresent');

          if (!heightPresent) {
            // User exists but profile is incomplete - go to incomplete profile flow
            debugPrint(
                'Google registration: User exists with incomplete profile');
            EkaToast.show(
              context,
              message:
                  "Welcome back! Please complete your profile to continue.",
              type: EkaToastType.info,
              duration: const Duration(seconds: 3),
            );
            // Add google_id to registerResponse for storage
            registerResponse['google_id'] = userData['id'];
            return await _handleIncompleteProfile(registerResponse, context);
          } else {
            // User exists with complete profile - try to login
            debugPrint(
                'Google registration: User exists with complete profile - attempting login');
            EkaToast.show(
              context,
              message: "Account found! Signing you in...",
              type: EkaToastType.info,
            );
            return await _performGoogleLogin(userData, context);
          }
        } else if (registerResponse['message']
                ?.toString()
                .contains('registered successfully') ==
            true) {
          // New user registration successful
          debugPrint('Google registration: New user registered successfully');
          EkaToast.show(
            context,
            message: "Account created successfully! Signing you in...",
            type: EkaToastType.success,
          );

          try {
            return await _performGoogleLogin(userData, context);
          } catch (e) {
            if (e.toString().contains('not verified') ||
                e.toString().contains('verification')) {
              EkaToast.show(
                context,
                message:
                    "Account created! Please check your email for verification link.",
                type: EkaToastType.info,
              );
              return false;
            } else {
              rethrow;
            }
          }
        } else {
          // Check if there's a specific error message
          // But first, verify user status by attempting login
          // This handles cases where backend created user but returned error
          debugPrint(
              'Google registration: Unexpected response format - attempting login to verify user status');
          final loginResult = await _performGoogleLogin(userData, context);
          if (loginResult) {
            return true; // User exists and login worked
          }

          // If login also fails, show error message
          final errorMsg = registerResponse['error']?.toString() ??
              registerResponse['message']?.toString() ??
              '';
          final errorMessage = errorMsg.isNotEmpty
              ? errorMsg
              : "Unable to complete registration. Please try again.";

          debugPrint(
              'Google registration: Registration failed - $errorMessage');
          EkaToast.show(
            context,
            message: errorMessage,
            type: EkaToastType.error,
            duration: const Duration(seconds: 4),
          );
          return false;
        }
      } on DioException catch (regError) {
        // Handle registration errors - check for user_exists in ALL error responses
        final statusCode = regError.response?.statusCode;
        final errorResponse = regError.response?.data;
        final errorString = errorResponse?.toString() ?? '';

        debugPrint(
            'Google registration: Error - Status $statusCode - ${errorResponse?.toString()}');

        // First, check if response contains user_exists information (regardless of status code)
        Map<String, dynamic>? responseMap;
        if (errorResponse is Map) {
          responseMap = Map<String, dynamic>.from(errorResponse);
        }

        final userExists = responseMap?['user_exists'] == true;
        final heightPresent = responseMap?['height_present'] == true;

        // If user exists in error response, handle accordingly
        if (userExists) {
          debugPrint(
              'Google registration: User exists in error response - height_present: $heightPresent');

          if (!heightPresent) {
            // User exists but profile incomplete - go to incomplete profile
            EkaToast.show(
              context,
              message:
                  "Welcome back! Please complete your profile to continue.",
              type: EkaToastType.info,
              duration: const Duration(seconds: 3),
            );
            // Add google_id to responseMap for storage
            responseMap!['google_id'] = userData['id'];
            return await _handleIncompleteProfile(responseMap, context);
          } else {
            // User exists with complete profile - try login
            EkaToast.show(
              context,
              message: "Account found! Signing you in...",
              type: EkaToastType.info,
            );
            return await _performGoogleLogin(userData, context);
          }
        }

        // Check error string for user existence indicators
        if (errorString.contains('already exists') ||
            errorString.contains('duplicate') ||
            errorString.contains('user_exists') ||
            errorString.contains('User already exists')) {
          debugPrint(
              'Google registration: User exists detected from error message - attempting login');
          // Try to login instead to check profile status
          final loginResult = await _performGoogleLogin(userData, context);
          if (loginResult) {
            return true; // Login successful
          }
          // If login also fails, fall through to show error
        }

        // Handle specific status codes
        if (statusCode == 500) {
          // Server error - user might have been created, try login first
          debugPrint(
              'Google registration: Server error (500) - attempting login to verify user status');
          final loginResult = await _performGoogleLogin(userData, context);
          if (loginResult) {
            return true; // User exists and login worked
          }

          // Login failed, show server error
          EkaToast.show(
            context,
            message:
                "Server error during registration. Please try again later.",
            type: EkaToastType.error,
            duration: const Duration(seconds: 4),
          );
          return false;
        } else if (statusCode == 400 || statusCode == 409) {
          // Bad request or conflict - check if we can login
          debugPrint(
              'Google registration: Status $statusCode - attempting login to verify user status');
          final loginResult = await _performGoogleLogin(userData, context);
          if (loginResult) {
            return true; // User exists and login worked
          }

          // Show specific error message if available
          final errorMessage = responseMap != null
              ? (responseMap['error']?.toString() ??
                  responseMap['message']?.toString() ??
                  "Unable to complete registration. Please try again.")
              : "Unable to complete registration. Please try again.";

          debugPrint('Google registration: Error - $errorMessage');
          EkaToast.show(
            context,
            message: errorMessage,
            type: EkaToastType.error,
            duration: const Duration(seconds: 4),
          );
          return false;
        }

        // For other errors, try login to verify user status before showing error
        debugPrint(
            'Google registration: Unexpected error - attempting login to verify user status');
        final loginResult = await _performGoogleLogin(userData, context);
        if (loginResult) {
          return true; // User exists and login worked
        }

        rethrow;
      } catch (e) {
        debugPrint("Google registration error: $e");
        rethrow;
      }
    } catch (e) {
      debugPrint("Google registration: Unexpected error - $e");

      // Before showing error, try login to check if user was actually created
      debugPrint(
          'Google registration: Unexpected error - attempting login to verify user status');
      try {
        final loginResult = await _performGoogleLogin(userData, context);
        if (loginResult) {
          return true; // User exists and login worked
        }
      } catch (loginError) {
        debugPrint(
            'Google registration: Login attempt after error also failed - $loginError');
      }

      EkaToast.show(
        context,
        message: "Registration failed. Please try again.",
        type: EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
      return false;
    }
  }

  // NOTE: Apple sign-in flow has been moved to AppleAuthService to avoid duplication.
  // Keep AuthService focused on email/password and Google OAuth flows.

  // Unified success handler for Google/Apple
  Future<bool> _handleSuccessfulSocialLogin(
    Map<String, dynamic> response,
    String? email,
    BuildContext context, {
    String? googleDisplayName,
  }) async {
    await _persistTokens(response);
    await _prepareSessionForNewUser();

    final bool heightPresent = response['height_present'] ?? false;
    if (!heightPresent) {
      return await _handleIncompleteProfile(response, context,
          googleDisplayName: googleDisplayName);
    }

    // Pick the best name we have, in order:
    // 1. backend username (preferred — what the user chose at signup)
    // 2. backend full_name
    // 3. Google's displayName (e.g. "Ganesh") — fallback when backend
    //    matched the existing email but didn't echo the username back
    // 4. local part of email
    String bestName(String? fromResponse) {
      final r = (fromResponse ?? '').trim();
      if (r.isNotEmpty) return r;
      final dn = (googleDisplayName ?? '').trim();
      if (dn.isNotEmpty) return dn;
      final e = (email ?? '').trim();
      if (e.contains('@')) return e.split('@').first;
      return e;
    }

    final resolvedUsername = bestName(response['username']?.toString());
    final resolvedFullName = bestName(
        response['full_name']?.toString() ?? response['username']?.toString());

    Globals.sharedPreferences
        .setString('user_id', response['user_id'] ?? email ?? '');
    Globals.sharedPreferences
        .setString('email', email ?? response['user_id'] ?? '');
    Globals.sharedPreferences.setString('username', resolvedUsername);
    Globals.sharedPreferences.setString('full_name', resolvedFullName);
    Globals.sharedPreferences.setBool('isLoggedIn', true);
    Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);

    EkaToast.show(
      context,
      message: "Welcome, $resolvedUsername!\nYou have successfully logged in.",
      type: EkaToastType.success,
    );

    await _persistProfileFlagsFromLogin(response);

    final workoutTime = response['preferred_workout_time'];
    if (workoutTime != null && workoutTime.toString().isNotEmpty) {
      Globals.sharedPreferences
          .setString('preferred_workout_time', workoutTime.toString());
    }

    final weightValue = response['weight'];
    if (weightValue != null && weightValue.toString().isNotEmpty) {
      Globals.sharedPreferences
          .setDouble('weight', double.tryParse(weightValue.toString()) ?? 0.0);
    } else {
      Globals.sharedPreferences.setDouble('weight', 0.0);
    }

    await _persistRoutineAndDayList(response);
    await OrgMembershipPrefs.applyFromLogin(response);
    SubscriptionController.notifyOrgPlanBadgeChanged();
    _runPostLoginSyncs(response);
    return true;
  }

  // Handle incomplete profile case
  Future<bool> _handleIncompleteProfile(
    Map<String, dynamic>? responseData,
    BuildContext context, {
    String? googleDisplayName,
  }) async {
    try {
      if (responseData != null) {
        final userId = responseData['user_id'] ?? '';

        // Pick a sensible display name even if backend left it blank.
        String pickName(String? v) {
          final s = (v ?? '').trim();
          if (s.isNotEmpty) return s;
          final dn = (googleDisplayName ?? '').trim();
          if (dn.isNotEmpty) return dn;
          if (userId is String && (userId).contains('@')) {
            return (userId).split('@').first;
          }
          return '';
        }

        final resolvedUsername = pickName(responseData['username']?.toString());
        final resolvedFullName = pickName(
            responseData['full_name']?.toString() ??
                responseData['username']?.toString());

        await Globals.sharedPreferences.setString('user_id', userId);
        await Globals.sharedPreferences.setString('email', userId);
        await Globals.sharedPreferences.setString('username', resolvedUsername);
        await Globals.sharedPreferences
            .setString('full_name', resolvedFullName);
        await Globals.sharedPreferences.setBool('isLoggedIn', true);
        await Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);
        await Globals.sharedPreferences.setBool('first_time_user', true);
        LoggedInAccessPermissions.markPendingAfterLogin();
        await Globals.sharedPreferences.setString('gender', '');
        await Globals.sharedPreferences.setDouble('weight', 0.0);

        // Store Google password placeholder for profile completion
        // Backend uses 'google_1234' as password for Google users
        // This is needed for profile completion API to work
        await Globals.sharedPreferences.setString('password', 'google_1234');

        // Store google_id if available for backend lookup during profile completion
        // This helps backend find/update user entry in database
        final googleId = responseData['google_id'];
        if (googleId != null && googleId.toString().isNotEmpty) {
          await Globals.sharedPreferences
              .setString('google_id', googleId.toString());
          await Globals.sharedPreferences.setString('google_user', 'yes');
        }

        await Globals.sharedPreferences.setString('mobile_number', '');
        await Globals.sharedPreferences.setString('referral_code', '');
        await Globals.sharedPreferences.setDouble('bmi', 0.0);
        await Globals.sharedPreferences.setString('selectedShape', '');

        unawaited(_refreshDrawerUserData());

        EkaToast.show(
          context,
          message: "Welcome back! Please complete your profile to continue.",
          type: EkaToastType.info,
        );

        return true;
      } else {
        EkaToast.show(
          context,
          message: "Please complete your profile to continue.",
          type: EkaToastType.info,
        );
        return false;
      }
    } catch (e) {
      debugPrint("Error handling incomplete profile: $e");
      EkaToast.show(
        context,
        message: "Please complete your profile to continue.",
        type: EkaToastType.info,
      );
      return false;
    }
  }

  Future<void> _persistProfileFlagsFromLogin(Map<String, dynamic> response) async {
    final prefs = Globals.sharedPreferences;
    final firstTime = response['first_time_user'] == true;
    await prefs.setBool('first_time_user', firstTime);
    await prefs.setBool('is_test_user', response['is_test_user'] == true);
    await prefs.setString('gender', (response['gender'] ?? '').toString());

    if (!firstTime) {
      await ProfileCompletionStatus.clearIntroSkipped();
    }

    double? parseNum(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    final height = parseNum(response['height']);
    final weight = parseNum(response['weight']);
    final bmi = parseNum(response['BMI'] ?? response['bmi']);
    final bmr = parseNum(response['BMR'] ?? response['bmr']);
    if (height != null && height > 0) await prefs.setDouble('height', height);
    if (weight != null && weight > 0) await prefs.setDouble('weight', weight);
    if (bmi != null && bmi > 0) await prefs.setDouble('bmi', bmi);
    if (bmr != null && bmr > 0) await prefs.setDouble('bmr', bmr);
  }

  Future<void> _persistRoutineAndDayList(
    Map<String, dynamic> response,
  ) async {
    final dynamic srRaw =
        response['selected_routine'] ?? response['selected_routine_id'];
    int? selectedRoutine;
    if (srRaw is int) {
      selectedRoutine = srRaw;
    } else if (srRaw is num) {
      selectedRoutine = srRaw.toInt();
    } else if (srRaw is String) {
      selectedRoutine = int.tryParse(srRaw);
    }

    if (selectedRoutine != null && selectedRoutine > 0) {
      await Globals.sharedPreferences
          .setInt('selected_routine', selectedRoutine);
    } else {
      await Globals.sharedPreferences.remove('selected_routine');
    }

    //  NEW: Save complete routine details from backend response
    final dynamic routineDetails = response['selected_routine_details'];
    if (routineDetails is Map<String, dynamic>) {
      final routineJson = jsonEncode(routineDetails);
      await Globals.sharedPreferences
          .setString('selectedRoutineJson', routineJson);

      // Save routine name if available
      final routineName = routineDetails['routine_yoga_name'];
      if (routineName != null &&
          routineName is String &&
          routineName.isNotEmpty) {
        await Globals.sharedPreferences
            .setString('selectedRoutineName', routineName);
      }
    } else {
      // Clear routine JSON if not provided
      await Globals.sharedPreferences.remove('selectedRoutineJson');
      await Globals.sharedPreferences.remove('selectedRoutineName');
    }

    final dynamic dayListRaw = response['day_list'];
    List<int> dayList = [];
    if (dayListRaw is List) {
      dayList = dayListRaw
          .map((e) {
            if (e is int) return e;
            if (e is num) return e.toInt();
            if (e is String) {
              final v = int.tryParse(e);
              return v ?? -1;
            }
            return -1;
          })
          .where((e) => e >= 0)
          .toList();
    }

    final List<String> dayListStrings =
        dayList.map((e) => e.toString()).toList();
    await Globals.sharedPreferences.setStringList('day_list', dayListStrings);
    await Globals.sharedPreferences
        .setString('day_list_json', jsonEncode(dayList));
  }

  // Show dialog asking if user wants to logout from other device
  Future<bool?> _showLogoutOtherDeviceDialog(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.devices, color: AppColors.warning, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Already Logged In',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Your account is currently logged in on another device. Do you want to logout from that device and continue here?',
          style: TextStyle(fontSize: 15),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.grey,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text(
              'Logout & Continue',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Login with force_logout flag to terminate other device session
  Future<bool> _loginWithForceLogout(
    String userId,
    String password,
    BuildContext context,
  ) async {
    try {
      final payloadBase = {
        'user_id': userId,
        'password': password,
        'force_logout': true, // Flag to logout other devices
      };
      final payload = await _withDevicePayload(payloadBase);

      final requestObject = RequestObject(
        uri: URIConstants.login,
        payload: payload,
      );

      final response = await _apiClient.post(requestObject);

      if (response['status'] == 'success') {
        await _persistTokens(response);
        await _prepareSessionForNewUser();

        await Globals.sharedPreferences.setString('user_id', userId);
        await Globals.sharedPreferences.setString('email', userId);
        await Globals.sharedPreferences.setString('password', password);
        await Globals.sharedPreferences
            .setString('username', response['username'] ?? '');
        await Globals.sharedPreferences.setString(
            'full_name', response['full_name'] ?? response['username'] ?? '');
        await Globals.sharedPreferences.setBool('isLoggedIn', true);
        await _persistProfileFlagsFromLogin(response);

        final numWeight = response['weight'];
        final double safeWeight = numWeight is num ? numWeight.toDouble() : 0.0;
        await Globals.sharedPreferences.setDouble('weight', safeWeight);

        await _persistRoutineAndDayList(response);
        await OrgMembershipPrefs.applyFromLogin(response);
        await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
        SubscriptionController.notifyOrgPlanBadgeChanged();
        _runPostLoginSyncs(response);

        EkaToast.show(
          context,
          message:
              "Welcome, ${response['username']}!\nYou have successfully logged in.",
          type: EkaToastType.success,
        );

        return true;
      } else {
        EkaToast.show(
          context,
          message: response['error'] ?? "Login failed. Please try again.",
          type: EkaToastType.error,
        );
        return false;
      }
    } catch (e) {
      debugPrint("Force logout login error: $e");
      EkaToast.show(
        context,
        message: "Login failed. Please try again.",
        type: EkaToastType.error,
      );
      return false;
    }
  }

  // Google sign-in with force logout
  Future<bool> _googleSignInWithForceLogout(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final loginPayloadBase = {
        'google_id': userData['id'],
        'email': userData['email'],
        'id_token': userData['idToken'],
        'username': userData['displayName'] ?? userData['email']?.split('@')[0],
        'force_logout': true, // Force logout other devices
      };
      final loginPayload = await _withDevicePayload(loginPayloadBase);

      final loginRequest = RequestObject(
        uri: URIConstants.googleLogin,
        payload: loginPayload,
      );

      final loginResponse = await _apiClient.post(loginRequest);
      if (loginResponse['status'] == 'success') {
        return await _handleSuccessfulSocialLogin(
            loginResponse, userData['email'], context,
            googleDisplayName: userData['displayName']?.toString());
      }

      EkaToast.show(
        context,
        message: "Login failed. Please try again.",
        type: EkaToastType.error,
      );
      return false;
    } catch (e) {
      debugPrint("Google force logout login error: $e");
      EkaToast.show(
        context,
        message: "Login failed. Please try again.",
        type: EkaToastType.error,
      );
      return false;
    }
  }

  // Optional: idempotent FCM token update (switch to PUT route when backend is ready)
  Future<void> updateFcmToken({
    required String userId,
    required String fcmToken,
  }) async {
    try {
      // Preferred future path (backend RESTful route):
      // final req = RequestObject(
      //   uri: URIConstants.userFcmToken(userId), // e.g., /users/{id}/fcm-token (PUT)
      //   payload: {'fcm_token': fcmToken},
      // );
      // await _apiClient.put(req);

      // Current backend fallback:
      final req = RequestObject(
        uri: URIConstants.updateFcmToken, // POST /users/update-fcmtoken
        payload: {'user_id': userId, 'fcm_token': fcmToken},
      );
      await _apiClient.post(req, protected: true);
    } catch (e) {
      debugPrint("FCM token update error: $e");
    }
  }
}
