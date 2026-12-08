import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/core/config/globals.dart';
import '../../../app/navigation/routes/routes.dart';

/// Side menu while building a routine for a member — mirrors having a drawer on the
/// regular Create Routine screen without using [CustomDrawer] (profile/leaderboard are member-only).
class TrainerRoutineDrawer extends StatelessWidget {
  const TrainerRoutineDrawer({
    super.key,
    required this.onTrainerPanel,
  });

  /// Called after the drawer closes; clear draft prefs here, then navigate.
  final Future<void> Function() onTrainerPanel;

  Future<void> _logout(BuildContext context) async {
    Navigator.of(context).maybePop();
    await Globals.sharedPreferences.remove('trainer_access_token');
    await Globals.sharedPreferences.remove('trainer_refresh_token');
    await Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);
    if (context.mounted) context.go(Routes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final name =
        Globals.sharedPreferences.getString('trainer_name') ?? 'Trainer';
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Trainer',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: Theme.of(context).textTheme.bodyLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.groups_outlined),
              title: const Text('Trainer panel'),
              onTap: () async {
                Navigator.of(context).pop();
                await onTrainerPanel();
              },
            ),
            ListTile(
              leading: Icon(Icons.logout,
                  color: Theme.of(context).colorScheme.error),
              title: Text(
                'Log out',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}
