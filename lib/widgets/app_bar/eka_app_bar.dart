import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_brand.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/helpers/profile_avatar_asset.dart';
import '../../core/theme/app_colors.dart';

class EkaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EkaAppBar({
    super.key,
    this.title,
    this.showLogo = true,
    this.showBrandTitle = false,
    this.showBackButton = false,
    this.showMenuButton = false,
    this.onBack,
    this.onMenuTap,
    this.showProfileButton = false,
    this.onProfileTap,
    this.profileImageAsset,
    this.actions,
    this.centerTitle = false,
  });

  final String? title;
  final bool showLogo;
  final bool showBrandTitle;
  final bool showBackButton;
  final bool showMenuButton;
  final VoidCallback? onBack;
  final VoidCallback? onMenuTap;
  final bool showProfileButton;
  final VoidCallback? onProfileTap;
  final String? profileImageAsset;
  final List<Widget>? actions;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final onBar = AppColors.appBarForeground(brightness);
    final overlay =
        brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Material(
        color: AppColors.appBarSolidFill(brightness),
        child: SafeArea(
          bottom: false,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: brightness == Brightness.dark
                      ? AppColors.white.withValues(alpha: 0.08)
                      : AppColors.grey200,
                ),
              ),
            ),
            child: AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: AppColors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: centerTitle,
              foregroundColor: onBar,
              iconTheme: IconThemeData(color: onBar),
              leading: showBackButton
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed:
                          onBack ?? () => Navigator.maybeOf(context)?.pop(),
                    )
                  : null,
              title: centerTitle && title != null
                  ? Text(title!)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showLogo)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Image.asset(
                              AssetPaths.brandLogo,
                              height: showBrandTitle ? 36 : 40,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.self_improvement,
                                color: AppColors.tealCyan,
                                size: 32,
                              ),
                            ),
                          ),
                        if (showBrandTitle)
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  AppBrand.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: onBar,
                                  ),
                                ),
                                Text(
                                  AppBrand.tagline,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 4,
                                    color: AppColors.tealCyan,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (title != null)
                          Flexible(
                            child: Text(
                              title!,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: onBar,
                              ),
                            ),
                          ),
                      ],
                    ),
              actions: [
                ...?actions,
                if (showProfileButton)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: IconButton(
                      tooltip: 'Profile',
                      onPressed: onProfileTap,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      icon: CircleAvatar(
                        radius: 17,
                        backgroundColor: brightness == Brightness.dark
                            ? AppColors.surfaceDark
                            : AppColors.grey200,
                        child: ClipOval(
                          child: Image.asset(
                            profileImageAsset ?? ProfileAvatarAsset.fromPrefs(),
                            width: 34,
                            height: 34,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.person_rounded,
                              size: 20,
                              color: AppColors.primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (showMenuButton)
                  IconButton(
                    icon: const Icon(Icons.menu_rounded),
                    tooltip: 'Menu',
                    onPressed: onMenuTap,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}