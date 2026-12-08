import 'package:flutter/material.dart';

/// Profile steps — no top logo; spacing handled by body SafeArea.
class ProfileFlowAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ProfileFlowAppBar({
    super.key,
    this.showMenu = false,
    this.showHomeButton = false,
  });

  final bool showMenu;
  final bool showHomeButton;

  @override
  Size get preferredSize => Size.zero;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}