import '../config/globals.dart';

class OrgMembershipPrefs {
  static const _kOrgMember = 'is_org_member';
  static const _kCanMonitor = 'can_monitor_org_members';
  static const _kStaffRole = 'org_staff_role';
  static const _kOrgPlanName = 'org_plan_name';
  static const _kOrgName = 'org_name';
  static const _kProgramLocked = 'org_program_locked';

  static bool get isOrgMember =>
      Globals.sharedPreferences.getBool(_kOrgMember) ?? false;

  /// Org B2B leaderboard (team) vs global community board.
  static bool get usesOrgLeaderboard {
    if (isOrgMember) return true;
    final orgId = Globals.sharedPreferences.getInt('org_id');
    return orgId != null && orgId > 0;
  }

  static String get leaderboardScope =>
      usesOrgLeaderboard ? 'org' : 'public';

  /// Org portal admin or trainer (verified server-side or trainer session).
  static bool get isOrgStaff {
    if (Globals.sharedPreferences.getBool('isTrainerLoggedIn') ?? false) {
      return true;
    }
    final role = Globals.sharedPreferences.getString(_kStaffRole);
    return role == 'org_admin' || role == 'trainer';
  }

  static bool get canMonitorMembers => isOrgStaff;

  /// Org portal admin (mobile app login matched to org admin email).
  static bool get isOrgAdmin => staffRole == 'org_admin';

  /// B2B org members and trainers cannot buy personal B2C plans in-app.
  /// Org admins use [showOrgB2bSubscriptionInApp] for organisation B2B plans.
  static bool get hidePersonalSubscription =>
      isOrgMember || (isOrgStaff && !isOrgAdmin);

  /// Legacy alias — blocks B2C subscription screen only.
  static bool get hideSubscription => hidePersonalSubscription;

  /// Organisation admin: purchase / renew B2B plan from the member app.
  static bool get showOrgB2bSubscriptionInApp => isOrgAdmin;

  /// Org members with self-service off cannot change routine/days or create custom routines.
  /// Org admin / trainer app logins are never locked.
  static bool get lockMemberProgram {
    if (isOrgStaff) return false;
    if (!isOrgMember) return false;
    return Globals.sharedPreferences.getBool(_kProgramLocked) ?? true;
  }

  static String? get orgPlanName =>
      Globals.sharedPreferences.getString(_kOrgPlanName);

  static String? get organizationName {
    final name = Globals.sharedPreferences.getString(_kOrgName)?.trim();
    if (name != null && name.isNotEmpty) return name;
    return null;
  }

  /// Label on home app bar instead of crown / "Org plan".
  static String get orgPlanBadgeLabel {
    final name = orgPlanName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final b2b =
        Globals.sharedPreferences.getString('b2b_plan_name')?.trim();
    if (b2b != null && b2b.isNotEmpty) return b2b;
    final mirrored =
        Globals.sharedPreferences.getString('plan_name')?.trim();
    if (mirrored != null &&
        mirrored.isNotEmpty &&
        (isOrgMember || isOrgStaff)) {
      return mirrored;
    }
    return 'Org plan';
  }

  /// After /my-plan sync, persist the org B2B plan name for the app bar.
  static Future<void> refreshPlanNameFromSubscriptionCache() async {
    if (!isOrgMember && !isOrgStaff) {
      await Globals.sharedPreferences.remove(_kOrgPlanName);
      return;
    }

    final fromApi = orgPlanName?.trim();
    if (fromApi != null && fromApi.isNotEmpty) return;

    final b2b =
        Globals.sharedPreferences.getString('b2b_plan_name')?.trim();
    if (b2b != null && b2b.isNotEmpty) {
      await Globals.sharedPreferences.setString(_kOrgPlanName, b2b);
      return;
    }
    final plan =
        Globals.sharedPreferences.getString('plan_name')?.trim();
    if (plan != null && plan.isNotEmpty && (isOrgMember || isOrgStaff)) {
      await Globals.sharedPreferences.setString(_kOrgPlanName, plan);
    }
  }

  static String? get staffRole =>
      Globals.sharedPreferences.getString(_kStaffRole);

  static Future<void> _storeOrgPlanFields(Map<String, dynamic> data) async {
    var plan = data['org_plan_name']?.toString().trim();
    if (plan == null || plan.isEmpty) {
      final b2b = data['b2b_subscription'];
      if (b2b is Map) {
        final nested = b2b['plan'];
        if (nested is Map) {
          plan = nested['name']?.toString().trim();
        }
        plan ??= b2b['name']?.toString().trim();
      }
    }
    if (plan != null && plan.isNotEmpty) {
      await Globals.sharedPreferences.setString(_kOrgPlanName, plan);
    } else {
      await Globals.sharedPreferences.remove(_kOrgPlanName);
    }
    final orgName = data['org_name']?.toString().trim();
    if (orgName != null && orgName.isNotEmpty) {
      await Globals.sharedPreferences.setString(_kOrgName, orgName);
    } else {
      await Globals.sharedPreferences.remove(_kOrgName);
    }
    if (data.containsKey('org_program_locked')) {
      await Globals.sharedPreferences.setBool(
        _kProgramLocked,
        data['org_program_locked'] == true,
      );
    }
  }

  static Future<void> applyFromLogin(Map<String, dynamic> response) async {
    final isMember = response['is_org_member'] == true;
    final role = response['org_staff_role']?.toString();
    final canMonitor = response['can_monitor_members'] == true &&
        (role == 'org_admin' || role == 'trainer');

    await Globals.sharedPreferences.setBool(_kOrgMember, isMember);
    await Globals.sharedPreferences.setBool(_kCanMonitor, canMonitor);
    final isStaff = role == 'org_admin' || role == 'trainer';
    if (isStaff) {
      await Globals.sharedPreferences.setString(_kStaffRole, role!);
    } else {
      await Globals.sharedPreferences.remove(_kStaffRole);
    }

    if (isMember || isStaff) {
      await _storeOrgPlanFields(response);
      await refreshPlanNameFromSubscriptionCache();
    } else {
      await Globals.sharedPreferences.remove(_kOrgPlanName);
      await Globals.sharedPreferences.remove(_kOrgName);
      await Globals.sharedPreferences.remove(_kProgramLocked);
    }

    final orgId = response['org_id'];
    if (orgId != null) {
      final parsed = orgId is int ? orgId : int.tryParse('$orgId');
      if (parsed != null && parsed > 0) {
        await Globals.sharedPreferences.setInt('org_id', parsed);
      }
    } else if (!isMember) {
      await Globals.sharedPreferences.remove('org_id');
    }
  }

  static Future<void> applyFromUserProfile(Map<String, dynamic> user) async {
    final orgId = user['org_id'];
    final isMember =
        user['is_org_member'] == true || (orgId != null && '$orgId' != '0');
    await Globals.sharedPreferences.setBool(_kOrgMember, isMember);

    final role = user['org_staff_role']?.toString();
    final canMonitor = user['can_monitor_members'] == true &&
        (role == 'org_admin' || role == 'trainer');
    await Globals.sharedPreferences.setBool(_kCanMonitor, canMonitor);
    final isStaff = role == 'org_admin' || role == 'trainer';
    if (isStaff) {
      await Globals.sharedPreferences.setString(_kStaffRole, role!);
    } else {
      await Globals.sharedPreferences.remove(_kStaffRole);
    }

    if (isMember || isStaff) {
      await _storeOrgPlanFields(user);
    } else {
      await Globals.sharedPreferences.remove(_kOrgPlanName);
      await Globals.sharedPreferences.remove(_kOrgName);
      await Globals.sharedPreferences.remove(_kProgramLocked);
    }

    if (orgId != null) {
      final parsed = orgId is int ? orgId : int.tryParse('$orgId');
      if (parsed != null && parsed > 0) {
        await Globals.sharedPreferences.setInt('org_id', parsed);
      }
    } else if (!isMember) {
      await Globals.sharedPreferences.remove('org_id');
    }
  }

  static Future<void> setTrainerMonitorAccess() async {
    await Globals.sharedPreferences.setBool(_kCanMonitor, true);
    await Globals.sharedPreferences.setString(_kStaffRole, 'trainer');
  }

  static Future<void> clear() async {
    await Globals.sharedPreferences.remove(_kOrgMember);
    await Globals.sharedPreferences.remove(_kCanMonitor);
    await Globals.sharedPreferences.remove(_kStaffRole);
    await Globals.sharedPreferences.remove('org_id');
    await Globals.sharedPreferences.remove(_kOrgPlanName);
    await Globals.sharedPreferences.remove(_kOrgName);
    await Globals.sharedPreferences.remove(_kProgramLocked);
  }
}
