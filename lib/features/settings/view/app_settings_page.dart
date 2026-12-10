import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/core/controllers/app_theme_controller.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../widgets/custom_appbar.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../widgets/drawer/widgets/daily_calorie_goal_settings_section.dart';
import '../../../widgets/drawer/controllers/drawer_controller.dart';
import '../../step_counter/widgets/step_counter_background_settings_tile.dart';
import '../navigation/app_settings_navigation.dart';

class AppSettingsPage extends StatelessWidget {
  const AppSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final drawer = Get.isRegistered<DrawerControllerX>()
        ? Get.find<DrawerControllerX>()
        : Get.put(DrawerControllerX());
    final textColor = HomeScreenTheme.bodyText(context);
    final muted = HomeScreenTheme.mutedText(context);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: HomeScreenTheme.pageBackground(context),
      appBar: const CustomAppBar(
        title: 'Settings',
        showBackButton: true,
        showMenu: false,
        showHomeButton: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _sectionTitle(context, 'Appearance', tt),
          const _ThemePreferenceCard(),
          const SizedBox(height: 20),
          _sectionTitle(context, 'Activity goal', tt),
          Card(
            elevation: 0,
            color: HomeScreenTheme.cardSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: HomeScreenTheme.border(context)),
            ),
            child: DailyCalorieGoalSettingsSection(settingsTextColor: textColor),
          ),
          const SizedBox(height: 20),
          _sectionTitle(context, 'Step counter', tt),
          Card(
            elevation: 0,
            color: HomeScreenTheme.cardSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: HomeScreenTheme.border(context)),
            ),
            child: const StepCounterBackgroundSettingsTile(),
          ),
          const SizedBox(height: 20),
          _sectionTitle(context, 'Notifications', tt),
          Obx(
            () => Card(
              elevation: 0,
              color: HomeScreenTheme.cardSurface(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: HomeScreenTheme.border(context)),
              ),
              child: SwitchListTile(
                title: Text(
                  'Push notifications',
                  style: tt.titleSmall?.copyWith(color: textColor),
                ),
                subtitle: Text(
                  'Workout reminders and updates',
                  style: tt.bodySmall?.copyWith(color: muted),
                ),
                value: drawer.isNotificationsEnabled.value,
                onChanged: drawer.toggleNotifications,
                activeTrackColor:
                    HomeScreenTheme.tabSelected(context).withValues(alpha: 0.35),
                activeColor: HomeScreenTheme.tabSelected(context),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle(context, 'Support', tt),
          _navTile(
            context,
            tt: tt,
            icon: Icons.speed_rounded,
            title: 'Performance',
            subtitle: 'Camera quality, ML frame rate & pose model',
            onTap: AppSettingsNavigation.openPerformanceSettings,
          ),
          const SizedBox(height: 12),
          _navTile(
            context,
            tt: tt,
            icon: Icons.delete_outline_rounded,
            title: 'Delete my account',
            subtitle: 'Permanently remove your data',
            titleColor: AppColors.red600,
            onTap: () => drawer.deactivateAccount(context),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
    TextTheme tt,
  ) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: tt.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: HomeScreenTheme.mutedText(context),
        ),
      ),
    );
  }

  Widget _navTile(
    BuildContext context, {
    required TextTheme tt,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      color: HomeScreenTheme.cardSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: HomeScreenTheme.border(context)),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: titleColor ?? HomeScreenTheme.tabSelected(context),
        ),
        title: Text(
          title,
          style: tt.titleSmall?.copyWith(
            fontWeight: FontWeight.w500,
            color: titleColor ?? HomeScreenTheme.bodyText(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: tt.bodySmall?.copyWith(
            color: HomeScreenTheme.mutedText(context),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: HomeScreenTheme.mutedText(context),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _ThemePreferenceCard extends StatelessWidget {
  const _ThemePreferenceCard();

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<AppThemeController>();
    final textColor = HomeScreenTheme.bodyText(context);
    final tt = Theme.of(context).textTheme;

    return Obx(() {
      final selected = themeController.preference.value;
      return Card(
        elevation: 0,
        color: HomeScreenTheme.cardSurface(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: HomeScreenTheme.border(context)),
        ),
        child: Column(
          children: AppThemePreference.values.map((option) {
            return RadioListTile<AppThemePreference>(
              value: option,
              groupValue: selected,
              onChanged: (value) {
                if (value != null) themeController.setPreference(value);
              },
              activeColor: HomeScreenTheme.tabSelected(context),
              title: Text(
                option.label,
                style: tt.bodyMedium?.copyWith(color: textColor),
              ),
            );
          }).toList(),
        ),
      );
    });
  }
}