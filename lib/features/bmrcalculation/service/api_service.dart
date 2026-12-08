// ignore_for_file: use_build_context_synchronously
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:get/get.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/auth/token_refresh_starter.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../core/theme/app_colors.dart';

class BMRService extends GetxService {
  final APIClient _api;
  final TokenStorage _tokens;

  BMRService({
    required APIClient apiClient,
    required TokenStorage tokens,
  })  : _api = apiClient,
        _tokens = tokens;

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
    } catch (_) {}
    return {'device_model': model, 'device_os': os};
  }

  Future<String?> _getAppVersion() async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      return pkg.version;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> withDeviceSnapshot(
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

  Future<Map<String, dynamic>> submitBMR({
    required Map<String, dynamic> requestData,
    required bool protected,
  }) async {
    final enriched = await withDeviceSnapshot(requestData);
    final req = RequestObject(
      uri: URIConstants.registerDetails,
      headers: const {'Content-Type': 'application/json'},
      payload: enriched,
    );
    final res = await _api.post(req, protected: false);

    // 🔑 Save tokens from response to fix 401 errors
    if (res['status'] == 'success') {
      final accessToken = res['access_token'] ?? res['access'];
      final refreshToken = res['refresh_token'] ?? res['refresh'];

      if (accessToken != null &&
          accessToken is String &&
          accessToken.isNotEmpty &&
          refreshToken != null &&
          refreshToken is String &&
          refreshToken.isNotEmpty) {
        try {
          await _tokens.save(access: accessToken, refresh: refreshToken);
          debugPrint('Tokens saved after BMR registration');

          // Start proactive token refresh service after successful registration
          TokenRefreshStarter.startTokenRefreshService();
        } catch (e) {
          debugPrint('Error saving tokens after BMR registration: $e');
        }
      } else {
        debugPrint('No tokens in BMR registration response');
      }
    }

    return res;
  }

  // Optional helpers for UI feedback (reusable)
  void showErrorSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.redAccent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 20, left: 20, right: 20),
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 6,
      ),
    );
  }

  Future<void> showSuccessDialog(
    BuildContext context, {
    required VoidCallback onContinue,
  }) async {
    final confetti = ConfettiController(duration: const Duration(seconds: 2));
    confetti.play();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: -30,
              child: ConfettiWidget(
                confettiController: confetti,
                blastDirectionality: BlastDirectionality.explosive,
                emissionFrequency: 0.05,
                numberOfParticles: 50,
                maxBlastForce: 50,
                minBlastForce: 20,
                gravity: 0.3,
                colors: const [
                  AppColors.teal500,
                  AppColors.teal300,
                  AppColors.teal700,
                  AppColors.white,
                  AppColors.teal400,
                ],
              ),
            ),
            // Put your styled success content here (logo, texts, CTA)
          ],
        ),
      ),
    );
    confetti.dispose();
    onContinue();
  }
}
