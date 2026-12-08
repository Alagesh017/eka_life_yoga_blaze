// lib/features/subscription/service/pro_approval_service.dart
//
// Wraps the re-registration approval endpoint. When a fresh account is created
// for an email that previously held a paid (Pro) plan, the backend marks the
// new user with `pro_approval_required=true`. The mobile app surfaces a
// blocking popup asking the user to "Ask for Approval" — tapping the button
// hits the endpoint below, which auto-approves the request and restores the
// stored subscription. The row is also persisted server-side for admin review.

import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';

class ProApprovalService extends GetxService {
  final APIClient _api;

  ProApprovalService(this._api);

  /// Calls `POST /users/request-pro-approval`. Idempotent — calling it after
  /// the flag has already been cleared still returns 200, so the UI can fire
  /// the call without worrying about double-tap races.
  Future<ProApprovalResult> requestApproval() async {
    try {
      final res = await _api.post(
        const RequestObject(uri: URIConstants.requestProApproval, payload: {}),
        protected: true,
      );
      final ok = res['status'] == 'success';
      return ProApprovalResult(
        success: ok,
        message: res['message']?.toString() ??
            (ok
                ? 'Approval recorded. Pro features restored.'
                : 'Could not record approval.'),
        proApprovalRequired: _coerceBool(res['pro_approval_required']) ?? !ok,
        proApprovalStatus: res['pro_approval_status']?.toString() ??
            res['pro_approval_admin_action']?.toString(),
        proApprovalNote: res['pro_approval_note']?.toString() ??
            res['pro_approval_admin_note']?.toString(),
        subscription: _asMap(res['subscription']),
      );
    } on DioException catch (e) {
      log('ProApprovalService.requestApproval Dio error: ${e.message}');
      final data = e.response?.data;
      final msg = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Network error. Please try again.';
      return ProApprovalResult(
        success: false,
        message: msg,
        proApprovalRequired: true,
      );
    } catch (e) {
      log('ProApprovalService.requestApproval error: $e');
      return const ProApprovalResult(
        success: false,
        message: 'Something went wrong. Please try again.',
        proApprovalRequired: true,
      );
    }
  }

  static bool? _coerceBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      if (s.isEmpty) return null;
      return s == 'true' || s == '1' || s == 'yes';
    }
    return null;
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }
}

class ProApprovalResult {
  final bool success;
  final String message;
  final bool proApprovalRequired;
  final String? proApprovalStatus;
  final String? proApprovalNote;
  final Map<String, dynamic>? subscription;

  const ProApprovalResult({
    required this.success,
    required this.message,
    required this.proApprovalRequired,
    this.proApprovalStatus,
    this.proApprovalNote,
    this.subscription,
  });
}
