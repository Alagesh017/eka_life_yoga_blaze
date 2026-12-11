import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';

class RoutineYogaDetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RoutineYogaDetailAppBar({
    super.key,
    required this.title,
    this.onMenuTap,
    this.showBackButton = true,
  });

  final String title;
  final VoidCallback? onMenuTap;
  final bool showBackButton;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final bg = isDark ? Colors.black : AppColors.white;
    final fg = isDark ? AppColors.white : AppColors.headingColor;

    return AppBar(
      backgroundColor: bg,
      foregroundColor: fg,
      iconTheme: IconThemeData(color: fg),
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: true,
      automaticallyImplyLeading: showBackButton,
      leading: showBackButton
          ? IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: fg, size: 20),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: fg,
          letterSpacing: -0.2,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.menu_rounded, color: fg, size: 26),
          onPressed: onMenuTap ?? () => Scaffold.of(context).openEndDrawer(),
        ),
      ],
    );
  }
}
