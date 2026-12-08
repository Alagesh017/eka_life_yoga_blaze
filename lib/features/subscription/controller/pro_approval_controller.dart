// lib/features/subscription/controller/pro_approval_controller.dart
//
// Drives the "Ask for Approval" CTA that appears wherever the app would
// otherwise show an "Upgrade to Pro" prompt for a re-registered user with
// a previous paid plan.
//
// The flow:
//   1. Login/register/my-plan API responses set `pro_approval_required=true`.
//      We mirror it into SharedPreferences so the cached state survives
//      relaunches.
//   2. Pro-gated surfaces observe `isPending` and either render "Ask for
//      Approval" or, when the admin has held the request, a waiting state
//      with the admin comment.
//   3. On tap, [submitApproval] hits `POST /users/request-pro-approval`.
//      Fresh requests are auto-approved, but held requests remain blocked
//      until an admin releases them.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../service/pro_approval_service.dart';
import 'subscription_controller.dart';

class ProApprovalController extends GetxController {
  static ProApprovalController get to => Get.find();

  static const String _kPending = 'pro_approval_required';
  static const String _kPendingNote = 'pro_approval_note';
  static const String _kPendingStatus = 'pro_approval_status';

  final ProApprovalService _service;

  /// True while a previous Pro subscription is waiting for the user to tap
  /// "Ask for Approval". UI observes this to render the approval CTA in
  /// place of the standard "Upgrade to Pro" prompt.
  final RxBool isPending = false.obs;
  final RxString holdNote = ''.obs;
  final RxString approvalStatus = ''.obs;

  bool get isOnHold => approvalStatus.value == 'held';

  /// Set while the auto-approve request is in flight so multiple CTAs
  /// (banner / lock wall / sheet) can disable themselves simultaneously.
  final RxBool isSubmitting = false.obs;

  ProApprovalController(this._service);

  @override
  void onInit() {
    super.onInit();
    isPending.value = Globals.sharedPreferences.getBool(_kPending) ?? false;
    holdNote.value = Globals.sharedPreferences.getString(_kPendingNote) ?? '';
    approvalStatus.value =
        Globals.sharedPreferences.getString(_kPendingStatus) ?? '';
  }

  /// Persist the flag from any login/register endpoint response.
  Future<void> markPendingFromAuthResponse(
    Map<String, dynamic>? response,
  ) async {
    if (response == null) return;
    final raw = response['pro_approval_required'];
    final pending = _coerceBool(raw) ?? false;
    await _persist(
      pending,
      note: _extractNote(response),
      status: _extractStatus(response),
    );
  }

  /// Update the flag from any payload that already contains it (e.g. the
  /// `/subscriptions/individual/my-plan` response).
  Future<void> updateFromPayload(Map<String, dynamic>? payload) async {
    if (payload == null) return;
    if (!payload.containsKey('pro_approval_required')) return;
    final pending = _coerceBool(payload['pro_approval_required']) ?? false;
    await _persist(
      pending,
      note: _extractNote(payload),
      status: _extractStatus(payload),
    );
  }

  /// Clear the flag — used on logout so the next user starts clean.
  Future<void> reset() async {
    await _persist(false);
  }

  Future<void> _persist(bool pending, {String? note, String? status}) async {
    isPending.value = pending;
    await Globals.sharedPreferences.setBool(_kPending, pending);

    final normalizedStatus = (status ?? '').trim().toLowerCase();
    if (pending && normalizedStatus.isNotEmpty) {
      approvalStatus.value = normalizedStatus;
      await Globals.sharedPreferences
          .setString(_kPendingStatus, normalizedStatus);
    } else if (pending && status != null) {
      approvalStatus.value = '';
      await Globals.sharedPreferences.remove(_kPendingStatus);
    } else if (!pending) {
      approvalStatus.value = '';
      await Globals.sharedPreferences.remove(_kPendingStatus);
    }

    final trimmedNote = (note ?? '').trim();
    if (pending && trimmedNote.isNotEmpty) {
      holdNote.value = trimmedNote;
      await Globals.sharedPreferences.setString(_kPendingNote, trimmedNote);
    } else if (pending && note != null) {
      holdNote.value = '';
      await Globals.sharedPreferences.remove(_kPendingNote);
    } else if (!pending) {
      holdNote.value = '';
      await Globals.sharedPreferences.remove(_kPendingNote);
    }
  }

  /// Inline auto-approve handler. Returns `true` on success.
  ///
  /// Callers (LockWall button, upgrade banner, sheet, subscription plan
  /// hero card) wire this to their tap handler and let the reactive
  /// `isPending` flag drive their own dismiss/rebuild logic.
  Future<bool> submitApproval(BuildContext context) async {
    if (isSubmitting.value) return false;
    if (isOnHold) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.orange.shade700,
            content: const Text('Waiting for admin release.'),
          ),
        );
      }
      return false;
    }
    isSubmitting.value = true;
    try {
      final result = await _service.requestApproval();

      if (result.success) {
        await _persist(
          result.proApprovalRequired,
          note: result.proApprovalNote,
          status: result.proApprovalStatus,
        );
        await _refreshSubscription();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: Colors.teal.shade700,
              content: Text(result.message),
            ),
          );
        }
        return true;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade700,
            content: Text(result.message),
          ),
        );
      }
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> _refreshSubscription() async {
    try {
      await SubscriptionController.sync();
    } catch (_) {
      // Best-effort — the next /my-plan poll will recover the right state.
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

  static String? _extractNote(Map<String, dynamic> payload) {
    dynamic raw;
    if (payload.containsKey('pro_approval_note')) {
      raw = payload['pro_approval_note'];
    } else if (payload.containsKey('pro_approval_admin_note')) {
      raw = payload['pro_approval_admin_note'];
    } else if (payload.containsKey('admin_notes')) {
      raw = payload['admin_notes'];
    } else {
      return null;
    }
    if (raw == null) return '';
    final note = raw.toString().trim();
    return note;
  }

  static String? _extractStatus(Map<String, dynamic> payload) {
    dynamic raw;
    if (payload.containsKey('pro_approval_status')) {
      raw = payload['pro_approval_status'];
    } else if (payload.containsKey('pro_approval_admin_action')) {
      raw = payload['pro_approval_admin_action'];
    } else {
      return null;
    }
    if (raw == null) return '';
    return raw.toString().trim().toLowerCase();
  }
}
