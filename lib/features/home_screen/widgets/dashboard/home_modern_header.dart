import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/core/navigation/app_drawer_opener.dart';
import '../../../settings/navigation/app_settings_navigation.dart';
import '../../view/helpers/home_screen_theme.dart';

class HomeModernHeader extends StatelessWidget {
  const HomeModernHeader({
    super.key,
    required this.displayName,
    required this.avatarAsset,
    this.onNotificationsTap,
  });

  final String displayName;
  final String avatarAsset;
  final VoidCallback? onNotificationsTap;

  String get _firstName {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Yogi';
    return parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final titleColor =
        isDark ? Colors.white : const Color(0xFF1A1F2B);
    final iconBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white;
    final iconColor =
        isDark ? Colors.white : const Color(0xFF1A1F2B);
    final iconBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.06);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => AppDrawerOpener.open(context),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: iconBg,
                  backgroundImage: AssetImage(avatarAsset),
                ),
              ),
              const Spacer(),
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                bg: iconBg,
                border: iconBorder,
                color: iconColor,
                onTap: onNotificationsTap ??
                    () => AppSettingsNavigation.openAppSettings(),
              ),
              const SizedBox(width: 10),
              _HeaderIconButton(
                icon: Icons.settings_outlined,
                bg: iconBg,
                border: iconBorder,
                color: iconColor,
                onTap: AppSettingsNavigation.openAppSettings,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Hi $_firstName, let\'s check your activity!',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: titleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.bg,
    required this.border,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color bg;
  final Color border;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}