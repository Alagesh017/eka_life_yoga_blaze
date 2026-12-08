export 'member_app_drawer.dart';

import 'member_app_drawer.dart';

/// Alias for [MemberAppDrawer] (shell / legacy import path).
class EkaSideDrawer extends MemberAppDrawer {
  const EkaSideDrawer({
    super.key,
    required String? userName,
    super.onProfile,
    super.onSettings,
    super.onLogout,
    // Ignored — drawer shows Profile + Settings only.
    Object? sections,
    Object? userSubtitle,
    Object? headerGradient,
  }) : super(userName: userName ?? 'Guest');
}