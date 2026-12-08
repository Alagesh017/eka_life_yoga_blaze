import '../../../features/subscription/controller/subscription_controller.dart';
import '../auth/session_auth_gate.dart';
import '../config/globals.dart';
import '../http_client_interface/api_client.dart';
import '../http_client_interface/models/request_object.dart';
import 'org_membership_prefs.dart';

/// Syncs org member vs org staff (admin/trainer) flags from the API.
class OrgMembershipService {
  OrgMembershipService(this._api);

  final APIClient _api;

  static const _staffContextPath = '/org/mobile/staff/context';

  /// Refreshes org member / staff flags and B2B plan label from the API.
  Future<void> syncStaffContext() async {
    final isLoggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!isLoggedIn) return;

    await SessionAuthGate.ensureFreshAccessToken();

    try {
      final res = await _api.get(
        const RequestObject(uri: _staffContextPath),
        protected: true,
      );
      if (res['status'] == 'success') {
        await OrgMembershipPrefs.applyFromLogin(
          Map<String, dynamic>.from(res as Map),
        );
        await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
        SubscriptionController.notifyOrgPlanBadgeChanged();
      }
    } catch (_) {
      // Best-effort; login/profile flags still apply.
    }
  }

  /// Same as [syncStaffContext] — use after home refresh or portal changes.
  Future<void> syncMembershipFromServer() => syncStaffContext();

  Future<void> syncFromUserProfile(Map<String, dynamic> user) async {
    await OrgMembershipPrefs.applyFromUserProfile(user);
    final role = user['org_staff_role']?.toString();
    final canMonitor = user['can_monitor_members'] == true;
    await Globals.sharedPreferences.setBool(
      'can_monitor_org_members',
      canMonitor && _isStaffRole(role),
    );
    if (_isStaffRole(role)) {
      await Globals.sharedPreferences.setString('org_staff_role', role!);
    } else {
      await Globals.sharedPreferences.remove('org_staff_role');
    }
    await OrgMembershipPrefs.refreshPlanNameFromSubscriptionCache();
    SubscriptionController.notifyOrgPlanBadgeChanged();
  }

  static bool _isStaffRole(String? role) =>
      role == 'org_admin' || role == 'trainer';
}
