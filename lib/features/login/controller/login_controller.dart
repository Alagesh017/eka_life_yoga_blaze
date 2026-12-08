// ignore_for_file: use_build_context_synchronously

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../widgets/feedback/eka_toast.dart';
import '../service/social_auth_platform_service.dart';
import 'auth_controller.dart';
import 'login_state.dart';

class LoginController extends GetxController {
  final AuthController _authController;
  final SocialAuthPlatformService _socialAuth;

  final LoginState state = LoginState();

  LoginController(this._authController, this._socialAuth);

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return '* Email is required';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return '* Password is required';
    return null;
  }

  String? emailValidator(String? value) =>
      state.emailHasFocus.value ? null : _validateEmail(value);

  String? passwordValidator(String? value) =>
      state.passwordHasFocus.value ? null : _validatePassword(value);

  void onEmailChanged(String v) {
    state.email.value = v;
    if (state.emailHasFocus.value && state.emailErrorText.value != null) {
      state.emailErrorText.value = null;
    }
  }

  void onPasswordChanged(String v) {
    state.password.value = v;
    if (state.passwordHasFocus.value && state.passwordErrorText.value != null) {
      state.passwordErrorText.value = null;
    }
  }

  void onAgreeTerms(bool value) {
    state.agreeToTerms.value = value;
  }

  bool _ensureTermsAccepted(BuildContext context) {
    if (state.agreeToTerms.value) return true;
    EkaToast.show(
      context,
      message: 'Please agree to the Terms & Privacy Policy to continue.',
      type: EkaToastType.error,
    );
    return false;
  }

  Future<void> submitLogin(BuildContext context) async {
    FocusScope.of(context).unfocus();

    final emailErr = _validateEmail(state.email.value);
    final passErr = _validatePassword(state.password.value);
    state.emailErrorText.value = emailErr;
    state.passwordErrorText.value = passErr;

    if (emailErr != null || passErr != null) return;
    if (!_ensureTermsAccepted(context)) return;

    state.isLoading.value = true;
    try {
      final ok = await _authController.manualLogin(
        context,
        state.email.value.trim(),
        state.password.value,
      );
      if (ok) state.resetFields();
    } finally {
      state.isLoading.value = false;
    }
  }

  Future<void> handleGoogleSignIn(BuildContext context) async {
    if (!Platform.isAndroid) return;
    if (!_ensureTermsAccepted(context)) return;
    state.isSocialLoading.value = true;
    try {
      final userData = await _socialAuth.signInWithGoogle();
      if (userData != null) {
        await _authController.googleLogin(context, userData);
      } else {
        EkaToast.show(
          context,
          message: 'Unable to complete Google Sign In. Please try again.',
          type: EkaToastType.error,
        );
      }
    } on PlatformException catch (e) {
      final isCanceled = e.code == 'SIGN_IN_CANCELLED' || e.code == 'CANCELED';
      EkaToast.show(
        context,
        message: e.message ?? 'Google Sign In failed. Please try again.',
        type: isCanceled ? EkaToastType.info : EkaToastType.error,
      );
    } catch (e) {
      EkaToast.show(
        context,
        message: 'Google Sign In error: $e',
        type: EkaToastType.error,
      );
    } finally {
      state.isSocialLoading.value = false;
    }
  }

  Future<void> handleAppleSignIn(BuildContext context) async {
    if (!Platform.isIOS) return;
    if (!_ensureTermsAccepted(context)) return;
    state.isSocialLoading.value = true;
    try {
      final userData = await _socialAuth.signInWithApple();
      if (userData != null) {
        await _authController.appleLogin(context, userData);
      } else {
        EkaToast.show(
          context,
          message: 'Unable to complete Apple Sign In. Please try again.',
          type: EkaToastType.error,
        );
      }
    } on PlatformException catch (e) {
      final isCanceled = e.code == 'ERROR_CANCELED';
      EkaToast.show(
        context,
        message: e.message ?? 'Apple Sign In failed. Please try again.',
        type: isCanceled ? EkaToastType.info : EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      EkaToast.show(
        context,
        message: 'Apple Sign In error: $e',
        type: EkaToastType.error,
        duration: const Duration(seconds: 4),
      );
    } finally {
      state.isSocialLoading.value = false;
    }
  }

  void togglePasswordVisible() {
    state.passwordVisible.value = !state.passwordVisible.value;
  }

  void goToRegistration() {
    EkaToast.show(
      Get.context!,
      message: 'Registration flow coming soon.',
      type: EkaToastType.info,
    );
  }
}