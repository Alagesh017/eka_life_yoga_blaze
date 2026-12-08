// ignore_for_file: use_build_context_synchronously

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
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/services/logged_in_access_permissions.dart';
import '../../../core/theme/app_colors.dart';
class AppleAuthService extends GetxService {
  final APIClient _apiClient;
  final TokenStorage _tokens;

  AppleAuthService(this._apiClient, this._tokens);

  // ---- token helpers ----
  String? _accessOf(Map<String, dynamic> r) =>
      r['access_token'] ?? r['access'] ?? r['token'];
  String? _refreshOf(Map<String, dynamic> r) =>
      r['refresh_token'] ?? r['refresh'];

  Future<void> _persistTokens(Map<String, dynamic> r) async {
    final a = _accessOf(r);
    final b = _refreshOf(r);
    if (a != null && a.isNotEmpty && b != null && b.isNotEmpty) {
      await _tokens.save(access: a, refresh: b);

      // Start proactive token refresh service after successful login
      TokenRefreshStarter.startTokenRefreshService();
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
      // ignore and keep defaults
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

  // Public entry: Apple sign-in flow (login -> register fallback -> incomplete profile)
  Future<bool> appleSignIn(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final loginBase = {
        'apple_id': userData['id'],
        'email': userData['email'],
        'id_token': userData['idToken'],
      };
      final loginPayload = await _withDevicePayload(loginBase);

      // Validate idToken before making request
      if (loginPayload['id_token'] == null ||
          loginPayload['id_token'].toString().isEmpty) {
        debugPrint('Apple Sign In: idToken is missing or empty!');
        EkaToast.show(
          context,
          message:
              "Apple Sign In failed: Missing authentication token. Please try again.",
          type: EkaToastType.error,
          duration: const Duration(seconds: 4),
        );
        return false;
      }

      // Validate required fields
      if (loginPayload['apple_id'] == null ||
          loginPayload['apple_id'].toString().isEmpty) {
        debugPrint('Apple Sign In: apple_id is missing!');
        EkaToast.show(
          context,
          message:
              "Apple Sign In failed: Missing user identifier. Please try again.",
          type: EkaToastType.error,
          duration: const Duration(seconds: 4),
        );
        return false;
      }

      final loginRequest = RequestObject(
        uri: URIConstants.appleLogin,
        payload: loginPayload,
      );

      try {
        debugPrint(
            'Apple Sign In: Sending login request to ${URIConstants.appleLogin}');
        final loginResponse = await _apiClient.post(loginRequest);
        if (loginResponse['status'] == 'success') {
          // Tokens will be persisted inside _handleSuccessfulLogin
          EkaToast.show(
            context,
            message: "Signed in with Apple.",
            type: EkaToastType.success,
            duration: const Duration(seconds: 2),
          );
          return await _handleSuccessfulLogin(
            loginResponse,
            userData['email'],
            context,
          );
        } else {
          EkaToast.show(
            context,
            message: "Sign-in failed. Please try again.",
            type: EkaToastType.error,
            duration: const Duration(seconds: 4),
          );
        }
      } on DioException catch (e) {
        // Handle network errors (no response received)
        if (e.response == null) {
          final errorType = e.type.toString();
          debugPrint(
              'Apple Sign In: Network error - type: $errorType, message: ${e.message}');

          String errorMessage =
              "Unable to connect to the server. Please check your internet connection and try again.";

          if (errorType.contains('timeout')) {
            errorMessage =
                "Request timed out. Please check your internet connection and try again.";
          } else if (errorType.contains('connection')) {
            errorMessage =
                "Connection error. Please check your internet connection and try again.";
          }

          EkaToast.show(
            context,
            message: errorMessage,
            type: EkaToastType.error,
            duration: const Duration(seconds: 4),
          );
          return false;
        }

        final responseData = e.response?.data?.toString() ?? '';
        final responseMap = e.response?.data is Map
            ? Map<String, dynamic>.from(e.response!.data as Map)
            : null;

        // Handle concurrent login for Apple sign-in
        if (e.response?.statusCode == 409 &&
            responseMap != null &&
            responseMap['code'] == 'DEVICE_ALREADY_LOGGED_IN') {
          final shouldLogout = await _showLogoutOtherDeviceDialog(context);
          if (shouldLogout == true) {
            return await _appleSignInWithForceLogout(userData, context);
          }
          return false;
        }

        // Check for incomplete profile FIRST (before trying to register)
        // This handles the case where user exists but profile is incomplete
        if (e.response?.statusCode == 401 && responseMap != null) {
          final userExists = responseMap['user_exists'] == true;
          final heightPresent = responseMap['height_present'] == true;
          final hasIncompleteProfileMessage =
              responseData.contains('incomplete profile') ||
                  responseData.contains('Please complete your details') ||
                  responseData.contains('complete your profile');

          if (userExists && !heightPresent) {
            debugPrint('Apple Sign In: User exists with incomplete profile');
            EkaToast.show(
              context,
              message:
                  "Welcome back! Please complete your profile to continue.",
              type: EkaToastType.info,
              duration: const Duration(seconds: 3),
            );
            // Add apple_id to responseMap for storage
            responseMap['apple_id'] = userData['id'];
            return await _handleIncompleteProfile(responseMap, context);
          }

          if (hasIncompleteProfileMessage) {
            debugPrint(
                'Apple Sign In: Incomplete profile detected from message');
            EkaToast.show(
              context,
              message: "Please complete your profile to continue.",
              type: EkaToastType.info,
              duration: const Duration(seconds: 3),
            );
            // Add apple_id to responseMap for storage
            responseMap['apple_id'] = userData['id'];
            return await _handleIncompleteProfile(responseMap, context);
          }
        }

        // Handle user not found - only register if user truly doesn't exist
        if (e.response?.statusCode == 404 ||
            e.response?.statusCode == 400 ||
            (e.response?.statusCode == 401 &&
                responseMap != null &&
                responseMap['user_exists'] != true) ||
            responseData.contains('not found') ||
            responseData.contains('does not exist') ||
            responseData.contains('UID mismatch') ||
            responseData.contains('Email mismatch') ||
            responseData.contains('User not verified') ||
            responseData.contains('Invalid Apple token') ||
            responseData.contains('Please register first')) {
          EkaToast.show(
            context,
            message: "No Apple account found. Creating a new account…",
            type: EkaToastType.info,
            duration: const Duration(seconds: 3),
          );
          return await _registerAppleUser(userData, context);
        } else {
          // For other 401 errors or unexpected responses, rethrow
          rethrow;
        }
      }

      return false;
    } on DioException catch (e) {
      // Handle network errors (no response) in outer catch
      if (e.response == null) {
        final errorType = e.type.toString();
        debugPrint(
            'Apple Sign In (outer catch): Network error - type: $errorType, message: ${e.message}');

        String errorMessage =
            "Unable to connect to the server. Please check your internet connection and try again.";

        if (errorType.contains('timeout')) {
          errorMessage =
              "Request timed out. Please check your internet connection and try again.";
        } else if (errorType.contains('connection')) {
          errorMessage =
              "Connection error. Please check your internet connection and try again.";
        }

        EkaToast.show(
          context,
          message: errorMessage,
          type: EkaToastType.error,
          duration: const Duration(seconds: 4),
        );
        return false;
      }

      // Handle server errors with response
      final msg = e.response?.data is Map
          ? (e.response?.data['error'] ??
              e.response?.data['message'] ??
              "Unexpected error. Please try again.")
          : "Unexpected error. Please try again.";
      EkaToast.show(
        context,
        message: msg.toString(),
        type: EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
      return false;
    } catch (e) {
      debugPrint('Apple Sign In: Unexpected error - $e');
      EkaToast.show(
        context,
        message: "An unexpected error occurred. Please try again.",
        type: EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
      return false;
    }
  }

  Future<bool> _registerAppleUser(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final email = (userData['email'] ?? '').toString();
      final displayName = (userData['displayName'] ?? '').toString().trim();

      final baseId = (userData['id'] ?? '').toString();

      // Better username generation with multiple fallbacks
      String username;
      if (displayName.isNotEmpty) {
        // Use display name if available
        username = displayName;
      } else if (email.isNotEmpty) {
        // Extract name from email (e.g., "john.doe@email.com" -> "John Doe")
        final emailPrefix = email.split('@')[0];
        // Try to split on common separators and capitalize
        if (emailPrefix.contains('.')) {
          final parts = emailPrefix.split('.');
          username = parts
              .map((part) => part.isEmpty
                  ? ''
                  : part[0].toUpperCase() +
                      (part.length > 1 ? part.substring(1).toLowerCase() : ''))
              .where((part) => part.isNotEmpty)
              .join(' ');
        } else if (emailPrefix.contains('_')) {
          final parts = emailPrefix.split('_');
          username = parts
              .map((part) => part.isEmpty
                  ? ''
                  : part[0].toUpperCase() +
                      (part.length > 1 ? part.substring(1).toLowerCase() : ''))
              .where((part) => part.isNotEmpty)
              .join(' ');
        } else {
          // Single word - capitalize first letter
          username = emailPrefix.isNotEmpty
              ? emailPrefix[0].toUpperCase() +
                  (emailPrefix.length > 1
                      ? emailPrefix.substring(1).toLowerCase()
                      : '')
              : 'User';
        }
      } else {
        // Last resort: use baseId but with better formatting
        username = baseId.isNotEmpty
            ? 'User ${baseId.substring(0, baseId.length.clamp(0, 8))}'
            : 'User';
      }

      final registerBase = {
        'apple_id': baseId,
        'email': email,
        'username': username,
        'id_token': userData['idToken'],
      };
      final registerPayload = await _withDevicePayload(registerBase);

      final registerRequest = RequestObject(
        uri: URIConstants.appleRegister,
        payload: registerPayload,
      );

      try {
        final registerResponse = await _apiClient.post(registerRequest);

        // Persist routine/day_list if present
        await _persistRoutineAndDayList(registerResponse);

        // If backend issues tokens on register, persist them
        await _persistTokens(registerResponse);

        // Check for user_exists FIRST (before checking success message)
        // This handles the case where account was deleted and user is re-registering
        if (registerResponse['user_exists'] == true) {
          final heightPresent = registerResponse['height_present'] == true;
          debugPrint(
              'Apple registration: User exists - height_present: $heightPresent');

          if (!heightPresent) {
            // User exists but profile is incomplete - go to incomplete profile flow
            debugPrint(
                'Apple registration: User exists with incomplete profile');
            EkaToast.show(
              context,
              message:
                  "Welcome back! Please complete your profile to continue.",
              type: EkaToastType.info,
              duration: const Duration(seconds: 3),
            );
            // Add apple_id to registerResponse for storage
            registerResponse['apple_id'] = userData['id'];
            return await _handleIncompleteProfile(registerResponse, context);
          } else {
            // User exists with complete profile - try to login
            debugPrint(
                'Apple registration: User exists with complete profile - attempting login');
            EkaToast.show(
              context,
              message: "Account found! Signing you in...",
              type: EkaToastType.info,
            );
            return await _performAppleLogin(userData, context);
          }
        } else if (registerResponse['message']
                ?.toString()
                .contains('registered successfully') ==
            true) {
          // New user registration successful
          debugPrint('Apple registration: New user registered successfully');
          EkaToast.show(
            context,
            message: "Account created successfully! Signing you in...",
            type: EkaToastType.success,
          );
          return await _performAppleLogin(userData, context);
        } else {
          // Check if there's a specific error message
          // But first, verify user status by attempting login
          // This handles cases where backend created user but returned error
          debugPrint(
              'Apple registration: Unexpected response format - attempting login to verify user status');
          final loginResult = await _performAppleLogin(userData, context);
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

          debugPrint('Apple registration: Registration failed - $errorMessage');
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
            'Apple registration: Error - Status $statusCode - ${errorResponse?.toString()}');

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
              'Apple registration: User exists in error response - height_present: $heightPresent');

          if (!heightPresent) {
            // User exists but profile incomplete - go to incomplete profile
            EkaToast.show(
              context,
              message:
                  "Welcome back! Please complete your profile to continue.",
              type: EkaToastType.info,
              duration: const Duration(seconds: 3),
            );
            // Add apple_id to responseMap for storage
            responseMap!['apple_id'] = userData['id'];
            return await _handleIncompleteProfile(responseMap, context);
          } else {
            // User exists with complete profile - try login
            EkaToast.show(
              context,
              message: "Account found! Signing you in...",
              type: EkaToastType.info,
            );
            return await _performAppleLogin(userData, context);
          }
        }

        // Check error string for user existence indicators
        if (errorString.contains('already exists') ||
            errorString.contains('duplicate') ||
            errorString.contains('user_exists') ||
            errorString.contains('User already exists')) {
          debugPrint(
              'Apple registration: User exists detected from error message - attempting login');
          // Try to login instead to check profile status
          final loginResult = await _performAppleLogin(userData, context);
          if (loginResult) {
            return true; // Login successful
          }
          // If login also fails, fall through to show error
        }

        // Handle specific status codes
        if (statusCode == 500) {
          // Server error - user might have been created, try login first
          debugPrint(
              'Apple registration: Server error (500) - attempting login to verify user status');
          final loginResult = await _performAppleLogin(userData, context);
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
              'Apple registration: Status $statusCode - attempting login to verify user status');
          final loginResult = await _performAppleLogin(userData, context);
          if (loginResult) {
            return true; // User exists and login worked
          }

          // Show specific error message if available
          final errorMessage = responseMap != null
              ? (responseMap['error']?.toString() ??
                  responseMap['message']?.toString() ??
                  "Unable to complete registration. Please try again.")
              : "Unable to complete registration. Please try again.";

          debugPrint('Apple registration: Error - $errorMessage');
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
            'Apple registration: Unexpected error - attempting login to verify user status');
        final loginResult = await _performAppleLogin(userData, context);
        if (loginResult) {
          return true; // User exists and login worked
        }

        rethrow;
      } catch (e) {
        debugPrint("Apple registration error: $e");
        rethrow;
      }
    } catch (e) {
      debugPrint("Apple registration: Unexpected error - $e");

      // Before showing error, try login to check if user was actually created
      debugPrint(
          'Apple registration: Unexpected error - attempting login to verify user status');
      try {
        final loginResult = await _performAppleLogin(userData, context);
        if (loginResult) {
          return true; // User exists and login worked
        }
      } catch (loginError) {
        debugPrint(
            'Apple registration: Login attempt after error also failed - $loginError');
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

  Future<bool> _performAppleLogin(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final loginBase = {
        'apple_id': userData['id'],
        'email': userData['email'],
        'id_token': userData['idToken'],
      };
      final loginPayload = await _withDevicePayload(loginBase);

      final loginRequest = RequestObject(
        uri: URIConstants.appleLogin,
        payload: loginPayload,
      );

      try {
        final loginResponse = await _apiClient.post(loginRequest);

        if (loginResponse['status'] == 'success') {
          // Tokens will be persisted inside _handleSuccessfulLogin
          return await _handleSuccessfulLogin(
              loginResponse, userData['email'], context);
        } else {
          // Check for incomplete profile in response
          final userExists = loginResponse['user_exists'] == true;
          final heightPresent = loginResponse['height_present'] == true;

          if (userExists && !heightPresent) {
            debugPrint('Apple login: User exists with incomplete profile');
            loginResponse['apple_id'] = userData['id'];
            return await _handleIncompleteProfile(loginResponse, context);
          }

          EkaToast.show(
            context,
            message: loginResponse['error']?.toString() ?? "Login failed.",
            type: EkaToastType.error,
          );
          return false;
        }
      } on DioException catch (e) {
        // Handle login errors - check for incomplete profile
        if (e.response?.statusCode == 401) {
          final responseData = e.response?.data;
          if (responseData is Map) {
            final responseMap = Map<String, dynamic>.from(responseData);
            final userExists = responseMap['user_exists'] == true;
            final heightPresent = responseMap['height_present'] == true;

            if (userExists && !heightPresent) {
              debugPrint(
                  'Apple login: User exists with incomplete profile (from error response)');
              responseMap['apple_id'] = userData['id'];
              return await _handleIncompleteProfile(responseMap, context);
            }
          }
        }

        // For other errors, return false (silently fail so caller can handle)
        debugPrint(
            "Apple Auto-Login error: ${e.response?.statusCode} - ${e.response?.data}");
        return false;
      }
    } catch (e) {
      debugPrint("Apple Auto-Login unexpected error: $e");
      return false; // Return false instead of rethrow so caller can handle
    }
  }

  // Unified login success handler
  Future<bool> _handleSuccessfulLogin(
    Map<String, dynamic> response,
    String? email,
    BuildContext context,
  ) async {
    await _persistTokens(response);

    final bool heightPresent = response['height_present'] ?? false;
    if (!heightPresent) {
      return await _handleIncompleteProfile(response, context);
    }

    Globals.sharedPreferences
        .setString('user_id', response['user_id'] ?? email ?? '');
    Globals.sharedPreferences
        .setString('email', email ?? response['user_id'] ?? '');
    Globals.sharedPreferences.setString('username', response['username'] ?? '');
    Globals.sharedPreferences.setString(
        'full_name', response['full_name'] ?? response['username'] ?? '');
    Globals.sharedPreferences.setBool('isLoggedIn', true);
    LoggedInAccessPermissions.markPendingAfterLogin();

    EkaToast.show(
      context,
      message:
          "Welcome, ${response['username']}!\nYou have successfully logged in.",
      type: EkaToastType.success,
    );

    Globals.sharedPreferences
        .setBool('first_time_user', response['first_time_user'] ?? false);
    Globals.sharedPreferences
        .setBool('is_test_user', response['is_test_user'] ?? false);
    Globals.sharedPreferences.setString('gender', response['gender'] ?? '');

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
    return true;
  }

  Future<bool> _handleIncompleteProfile(
    Map<String, dynamic>? responseData,
    BuildContext context,
  ) async {
    try {
      if (responseData != null) {
        final userId = responseData['user_id'] ?? '';
        Globals.sharedPreferences.setString('user_id', userId);
        Globals.sharedPreferences.setString('email', userId);
        Globals.sharedPreferences
            .setString('username', responseData['username'] ?? '');
        Globals.sharedPreferences.setString('full_name',
            responseData['full_name'] ?? responseData['username'] ?? '');
        Globals.sharedPreferences.setBool('isLoggedIn', true);
        LoggedInAccessPermissions.markPendingAfterLogin();
        Globals.sharedPreferences.setBool('first_time_user', true);
        Globals.sharedPreferences.setString('gender', '');
        Globals.sharedPreferences.setDouble('weight', 0.0);

        // Email already set above with userId

        // Store Apple password placeholder for profile completion
        // Backend uses 'apple_1234' as password for Apple users
        // This is needed for profile completion API to work
        await Globals.sharedPreferences.setString('password', 'apple_1234');

        // Store apple_id if available for backend lookup during profile completion
        // This helps backend find/update user entry in database
        final appleId = responseData['apple_id'];
        if (appleId != null && appleId.toString().isNotEmpty) {
          await Globals.sharedPreferences
              .setString('apple_id', appleId.toString());
        }

        Globals.sharedPreferences.setString('mobile_number', '');
        Globals.sharedPreferences.setString('referral_code', '');
        Globals.sharedPreferences.setDouble('bmi', 0.0);
        Globals.sharedPreferences.setString('selectedShape', '');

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

    // NEW: Save complete routine details from backend response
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

      debugPrint(
          ' [Apple] Saved routine details from login: ${routineDetails['routine_yoga_name']} (end_date: ${routineDetails['end_date']})');
    } else {
      // Clear routine JSON if not provided
      await Globals.sharedPreferences.remove('selectedRoutineJson');
      await Globals.sharedPreferences.remove('selectedRoutineName');
      debugPrint(' [Apple] No routine details in login response');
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

  // Apple sign-in with force logout
  Future<bool> _appleSignInWithForceLogout(
    Map<String, dynamic> userData,
    BuildContext context,
  ) async {
    try {
      final loginBase = {
        'apple_id': userData['id'],
        'email': userData['email'],
        'id_token': userData['idToken'],
        'force_logout': true, // Force logout other devices
      };
      final loginPayload = await _withDevicePayload(loginBase);

      final loginRequest = RequestObject(
        uri: URIConstants.appleLogin,
        payload: loginPayload,
      );

      final loginResponse = await _apiClient.post(loginRequest);
      if (loginResponse['status'] == 'success') {
        EkaToast.show(
          context,
          message: "Signed in with Apple.",
          type: EkaToastType.success,
          duration: const Duration(seconds: 2),
        );
        return await _handleSuccessfulLogin(
          loginResponse,
          userData['email'],
          context,
        );
      }

      EkaToast.show(
        context,
        message: "Login failed. Please try again.",
        type: EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
      return false;
    } catch (e) {
      debugPrint("Apple force logout login error: $e");
      EkaToast.show(
        context,
        message: "Login failed. Please try again.",
        type: EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
      return false;
    }
  }
}
