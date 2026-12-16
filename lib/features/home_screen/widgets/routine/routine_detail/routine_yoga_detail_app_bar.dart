import 'package:flutter/material.dart';

import '../../../../../widgets/custom_appbar.dart';

/// Top bar for today's yoga pose grid — matches shell [CustomAppBar] (Yoga tab / home).
class RoutineYogaDetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RoutineYogaDetailAppBar({
    super.key,
    this.title,
    this.onMenuTap,
    this.showBackButton = true,
    this.showHomeButton,
    this.showTitleInBar = true,
  });

  final String? title;
  final VoidCallback? onMenuTap;
  final bool showBackButton;
  final bool? showHomeButton;

  /// When false, only logo + menu (same as [YogaMenuTabPage] in the shell).
  final bool showTitleInBar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final barTitle = showTitleInBar ? title : null;
    return CustomAppBar(
      imagePath: 'assets/app_logo.png',
      title: barTitle,
      showBrandTitle: barTitle == null,
      showBackButton: showBackButton,
      showHomeButton: showHomeButton ?? showBackButton,
      showMenu: true,
      onMenuPressed: onMenuTap,
    );
  }
}