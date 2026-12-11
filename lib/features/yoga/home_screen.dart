import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../app/common/widgets_lib/shared_widgets/glass_bottom_nav_bar.dart';
import '../../app/core/controllers/app_theme_controller.dart';
import '../../features/home_screen/view/helpers/home_screen_theme.dart';
import '../../widgets/drawer/controllers/drawer_controller.dart';
import '../../widgets/drawer/view/drawer_view.dart';
import '../../app/core/shell/home_shell_controller.dart';
import 'bindings/yoga_bindings.dart';
import '../home_screen/controller/home_controller.dart';

const _navItems = [
  GlassBottomNavItem(
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    label: 'Home',
  ),
  GlassBottomNavItem(
    icon: Icons.self_improvement_outlined,
    activeIcon: Icons.self_improvement,
    label: 'Yoga',
  ),
  GlassBottomNavItem(
    icon: Icons.spa_outlined,
    activeIcon: Icons.spa,
    label: 'Meditation',
  ),
  GlassBottomNavItem(
    icon: Icons.directions_walk_outlined,
    activeIcon: Icons.directions_walk_rounded,
    label: 'Steps',
  ),
  GlassBottomNavItem(
    icon: Icons.list_alt_outlined,
    activeIcon: Icons.list_alt,
    label: 'Routine',
  ),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static void _ensureDependencies() {
    YogaBindings.registerServices();
    YogaBindings.registerControllers();
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>();
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureDependencies();

    final c = Get.isRegistered<HomeShellController>()
        ? Get.find<HomeShellController>()
        : Get.put(HomeShellController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      c.runShellSetupOnce(context);
    });

    return Obx(() {
      if (Get.isRegistered<AppThemeController>()) {
        Get.find<AppThemeController>().preference.value;
      }
      final overlay = HomeScreenTheme.systemUiOverlay(context);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay,
        child: MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: Scaffold(
          key: c.shellScaffoldKey,
          extendBody: true,
          backgroundColor: HomeScreenTheme.contentCanvas(context),
          onEndDrawerChanged: (open) {
            c.isEndDrawerOpen.value = open;
            DrawerControllerX.onEndDrawerChanged(open);
          },
          endDrawer: CustomDrawer(),
          body: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Obx(
                  () => ColoredBox(
                    color: HomeScreenTheme.contentCanvas(context),
                    child: RepaintBoundary(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: KeyedSubtree(
                          key: ValueKey<int>(c.currentIndex.value),
                          child: c.pages[c.currentIndex.value],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Obx(
                () => c.isEndDrawerOpen.value
                    ? const SizedBox.shrink()
                    : Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: GlassBottomNavBar(
                          items: _navItems,
                          currentIndex: c.currentIndex.value,
                          onTap: c.onNavTap,
                        ),
                      ),
              ),
            ],
          ),
        ),
        ),
      );
    });
  }
}
