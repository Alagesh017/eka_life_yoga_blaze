import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/core/config/globals.dart';
import '../../core/helpers/profile_avatar_asset.dart';
import '../../widgets/drawer/controllers/drawer_controller.dart';
import '../../widgets/eka_widgets.dart';
import '../home_screen/view/home_page.dart';
import '../home_screen/view/helpers/home_activity_navigation.dart';
import '../settings/navigation/app_settings_navigation.dart';
import '../yoga/bindings/yoga_bindings.dart';

/// Post-login shell — yoga home + drawer (simple UI).
class HomeShellPage extends StatefulWidget {
  const HomeShellPage({super.key});

  @override
  State<HomeShellPage> createState() => _HomeShellPageState();
}

class _HomeShellPageState extends State<HomeShellPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    YogaBindings.registerServices();
    YogaBindings.registerControllers();
  }

  String get _userName {
    final name = Globals.sharedPreferences.getString('full_name') ??
        Globals.sharedPreferences.getString('username');
    return (name?.trim().isNotEmpty ?? false) ? name!.trim() : 'Yogi';
  }

  Future<void> _logoutFromDrawer(BuildContext context) async {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    }
    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final navContext = Get.key.currentContext ?? Get.overlayContext;
    if (navContext == null) return;
    await Get.find<DrawerControllerX>().logout(navContext);
  }

  @override
  Widget build(BuildContext context) {
    return EkaPageScaffold(
      scaffoldKey: _scaffoldKey,
      useBrandBackground: false,
      appBar: EkaAppBar(
        showBrandTitle: true,
        showProfileButton: true,
        profileImageAsset: ProfileAvatarAsset.fromPrefs(),
        onProfileTap: AppSettingsNavigation.openProfile,
        showMenuButton: true,
        onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      endDrawer: MemberAppDrawer(
        userName: _userName,
        onSettings: AppSettingsNavigation.openAppSettings,
        onProfile: AppSettingsNavigation.openProfile,
        onActivity: () => HomeActivityNavigation.openActivity(context),
        onLogout: () => _logoutFromDrawer(context),
      ),
      body: HomePage(),
    );
  }
}