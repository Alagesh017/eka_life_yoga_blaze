import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

/// App bar: black fill, theme-color borders, centered title, bordered home/back.
class EkaCenterBorderAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const EkaCenterBorderAppBar({
    super.key,
    required this.title,
    this.onLeadingTap,
    this.leadingIcon = Icons.home_outlined,
    this.actions,
  });

  final String title;
  final VoidCallback? onLeadingTap;
  final IconData leadingIcon;
  final List<Widget>? actions;

  static const double _borderWidth = 1.2;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AppColors.black,
        child: SafeArea(
          bottom: false,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.black,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.primaryColor,
                  width: _borderWidth,
                ),
              ),
            ),
            child: SizedBox(
              height: kToolbarHeight,
              child: NavigationToolbar(
                leading: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: _BorderedIconButton(
                    icon: leadingIcon,
                    onTap: onLeadingTap ??
                        () => Navigator.maybeOf(context)?.pop(),
                  ),
                ),
                middle: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                ),
                centerMiddle: true,
                trailing: actions == null || actions!.isEmpty
                    ? const SizedBox(width: 56)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: actions!,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BorderedIconButton extends StatelessWidget {
  const _BorderedIconButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.black,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primaryColor,
              width: EkaCenterBorderAppBar._borderWidth,
            ),
          ),
          child: Icon(icon, size: 22, color: AppColors.primaryColor),
        ),
      ),
    );
  }
}