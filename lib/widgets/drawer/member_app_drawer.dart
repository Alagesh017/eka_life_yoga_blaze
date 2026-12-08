import 'package:flutter/material.dart';

import '../../core/constants/app_brand.dart';

/// Single app drawer — dark: black surface; light: white. Profile + Settings only.
class MemberAppDrawer extends StatelessWidget {
  const MemberAppDrawer({
    super.key,
    required this.userName,
    this.onProfile,
    this.onSettings,
    this.onActivity,
    this.onLogout,
  });

  final String userName;
  final VoidCallback? onProfile;
  final VoidCallback? onSettings;
  final VoidCallback? onActivity;
  final VoidCallback? onLogout;

  Color _surface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0A0A0A)
          : Colors.white;

  Color _onSurface(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  Color _muted(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);

  @override
  Widget build(BuildContext context) {
    final surface = _surface(context);
    final onSurface = _onSurface(context);
    final tt = Theme.of(context).textTheme;

    return Drawer(
      backgroundColor: surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              decoration: BoxDecoration(
                color: surface,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppBrand.fullName,
                    style: tt.labelSmall?.copyWith(
                      color: _muted(context),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    userName,
                    style: tt.titleLarge?.copyWith(
                      color: onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: Icon(Icons.person_outline, color: onSurface),
                    title: Text(
                      'Profile',
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: onSurface,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onProfile?.call();
                    },
                  ),
                  if (onActivity != null)
                    ListTile(
                      leading: Icon(Icons.event_outlined, color: onSurface),
                      title: Text(
                        'Yoga Activity',
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: onSurface,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onActivity?.call();
                      },
                    ),
                  ListTile(
                    leading: Icon(Icons.settings_outlined, color: onSurface),
                    title: Text(
                      'Settings',
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: onSurface,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onSettings?.call();
                    },
                  ),
                ],
              ),
            ),
            if (onLogout != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: onSurface,
                    side: BorderSide(color: Theme.of(context).dividerColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onLogout?.call();
                  },
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text('Log out'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}