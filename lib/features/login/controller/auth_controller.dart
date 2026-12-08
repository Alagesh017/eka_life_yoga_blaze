// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/config/globals.dart';
import '../../../widgets/feedback/eka_toast.dart';
import '../service/apple_auth_service.dart';
import '../service/auth_service.dart';
import 'auth_navigation.dart';

class AuthController extends GetxController {
  final AuthService _authService;
  final AppleAuthService _appleAuthService;
  final TokenStorage _tokenStorage;

  AuthController(
    this._authService,
    this._appleAuthService,
    this._tokenStorage,
  );

  Future<void> _waitForSecureTokens() async {
    for (var attempt = 0; attempt < 5; attempt++) {
      if (await _tokenStorage.hasTokens()) return;
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  Future<bool> manualLogin(
    BuildContext context,
    String email,
    String password,
  ) async {
    final userSuccess = await _authService.login(
      email,
      password,
      context,
      showErrors: false,
    );
    if (userSuccess) {
      await _waitForSecureTokens();
      await Globals.sharedPreferences.setString('email', email);
      AuthNavigation.afterSuccessfulAuth();
      return true;
    }

    final trainerSuccess = await _authService.trainerLogin(
      email,
      password,
      context,
      showErrors: false,
    );
    if (trainerSuccess) {
      AuthNavigation.afterSuccessfulAuth();
      return true;
    }

    EkaToast.show(
      context,
      message: 'Invalid email or password.',
      type: EkaToastType.error,
    );
    return false;
  }

  Future<void> googleLogin(
    BuildContext context,
    Map<String, dynamic> userData,
  ) async {
    final success = await _authService.googleSignIn(userData, context);
    if (!success) return;

    await _waitForSecureTokens();
    final isFirstTimeUser =
        Globals.sharedPreferences.getBool('first_time_user') ?? false;

    if (isFirstTimeUser) {
      final id = userData['id']?.toString() ?? '';
      await Globals.sharedPreferences.setString('password', 'google_$id');
      await Globals.sharedPreferences.setString('google_user', 'yes');
    }

    AuthNavigation.afterSuccessfulAuth();
  }

  Future<void> appleLogin(
    BuildContext context,
    Map<String, dynamic> userData,
  ) async {
    final success = await _appleAuthService.appleSignIn(userData, context);
    if (!success) return;

    await _waitForSecureTokens();
    final isFirstTimeUser =
        Globals.sharedPreferences.getBool('first_time_user') ?? false;

    if (isFirstTimeUser) {
      final id = userData['id']?.toString() ?? '';
      await Globals.sharedPreferences.setString('password', 'apple_$id');
    }

    AuthNavigation.afterSuccessfulAuth();
  }
}