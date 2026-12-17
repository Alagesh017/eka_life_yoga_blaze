import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/core/config/product_ui_config.dart';
import '../app/core/config/globals.dart';
import '../app/core/controllers/app_theme_controller.dart';
import '../app/core/org/org_membership_prefs.dart';
import '../app/core/navigation/app_drawer_opener.dart';
import '../app/core/shell/home_shell_controller.dart';
import '../app/navigation/routes/routes.dart';
import '../features/home_screen/view/helpers/home_screen_theme.dart';
import '../features/subscription/controller/subscription_controller.dart';
import '../app/common/constants/app_brand.dart';
import '../app/common/constants/image_path.dart';
import '../styles/themes/app_colors.dart';

class CustomAppBar extends StatefulWidget implements PreferredSizeWidget {
  /// Light theme app bar logo.
  static const String lightThemeLogo = ImagePath.brandLogoPNG;

  /// Dark theme app bar logo.
  static const String darkThemeLogo = ImagePath.brandLogoPNG;

  static String logoAssetForBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? darkThemeLogo : lightThemeLogo;
  }

  static bool _isDefaultBrandLogo(String? path) {
    if (path == null || path.isEmpty) return false;
    return path.contains('app_logo') ||
        path.contains('educer-logo') ||
        path == lightThemeLogo ||
        path == darkThemeLogo;
  }

  final String? imagePath;
  final String? title;
  final bool showMenu;
  final bool showHomeButton;
  final bool isHomePage;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final VoidCallback? onShare;
  final List<Widget>? customActions;
  final bool showCrown;

  /// Yoga home tab only: show [AppBrand.name] beside the logo.
  final bool showBrandTitle;

  /// Overrides default drawer open (home shell / scaffold end drawer).
  final VoidCallback? onMenuPressed;

  const CustomAppBar({
    super.key,
    this.imagePath,
    this.title,
    this.showMenu = true,
    this.showHomeButton = true,
    this.isHomePage = false,
    this.showBrandTitle = false,
    this.showBackButton = false,
    this.onBackPressed,
    this.onShare,
    this.customActions,
    this.showCrown = true,
    this.onMenuPressed,
  });

  @override
  State<CustomAppBar> createState() => _CustomAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _CustomAppBarState extends State<CustomAppBar> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..repeat(reverse: true);
    _shakeAnimation = Tween<double>(begin: -0.05, end: 0.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String? _resolvedLogoPath(Brightness brightness) {
    if (widget.imagePath == null) return null;
    if (CustomAppBar._isDefaultBrandLogo(widget.imagePath)) {
      return CustomAppBar.logoAssetForBrightness(brightness);
    }
    return widget.imagePath;
  }

  Widget _buildBar(BuildContext context, Brightness brightness) {
    final onBar = HomeScreenTheme.appBarChromeForeground(context);
    final logoPath = _resolvedLogoPath(brightness);

    final overlay = HomeScreenTheme.systemUiOverlay(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: PreferredSize(
        preferredSize: widget.preferredSize,
        child: Container(
          decoration: BoxDecoration(
            color: HomeScreenTheme.appBarSolidFill(context),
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
          systemOverlayStyle: overlay,
          foregroundColor: onBar,
          iconTheme: IconThemeData(color: onBar),
          centerTitle: false,
          titleSpacing: 0,
          leading: widget.showBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onBackPressed ??
                      () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          final router = GoRouter.maybeOf(context);
                          if (router != null && router.canPop()) {
                            router.pop();
                          } else if (Get.isRegistered<HomeShellController>()) {
                            Get.find<HomeShellController>()
                                .openTab(HomeShellController.homeTabIndex);
                          } else {
                            router?.go(Routes.yogaHome);
                          }
                        }
                      },
                )
              : null,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              if (logoPath != null)
                Padding(
                  padding: EdgeInsets.only(
                    left: 12,
                    right: widget.showBrandTitle ? 8 : 12,
                  ),
                  child: Image.asset(
                    logoPath,
                    height: widget.showBrandTitle ? 40 : 44,
                    fit: BoxFit.contain,
                  ),
                ),
              if (widget.showBrandTitle && widget.title == null)
                Flexible(
                  child: Text(
                    AppBrand.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.12,
                      color: onBar,
                    ),
                  ),
                ),
              if (widget.title != null)
                Flexible(
                  child: Text(
                    widget.title!,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: onBar,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          actions: [
            ...?widget.customActions,
            if (widget.isHomePage && OrgMembershipPrefs.isOrgStaff)
              IconButton(
                icon: const Icon(Icons.admin_panel_settings_outlined),
                tooltip: 'Member activity',
                onPressed: () => context.push(Routes.orgMemberMonitor),
              ),
            if (widget.isHomePage &&
                !ProductUiConfig.hideSubscriptionUi &&
                (OrgMembershipPrefs.isOrgMember ||
                    OrgMembershipPrefs.isOrgAdmin))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: GestureDetector(
                    onTap: OrgMembershipPrefs.isOrgAdmin
                        ? () => context.push(Routes.subscriptionPlan)
                        : null,
                    child: Get.isRegistered<SubscriptionController>()
                        ? Obx(() {
                            final sub = Get.find<SubscriptionController>();
                            final _ = sub.orgPlanBadgeVersion.value;
                            return ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                OrgMembershipPrefs.orgPlanBadgeLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: GoogleFonts.poppins(
                                  color: onBar,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  height: 1.15,
                                ),
                              ),
                            );
                          })
                        : ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: Text(
                              OrgMembershipPrefs.orgPlanBadgeLabel,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: GoogleFonts.poppins(
                                color: onBar,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                height: 1.15,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            if (widget.isHomePage &&
                !ProductUiConfig.hideSubscriptionUi &&
                !OrgMembershipPrefs.hidePersonalSubscription &&
                !OrgMembershipPrefs.isOrgAdmin &&
                widget.showCrown)
              _buildSubscriptionCrownAction(context),
            if (widget.onShare != null)
              IconButton(
                icon: const Icon(Icons.ios_share_rounded),
                tooltip: 'Share Activity',
                onPressed: widget.onShare,
              ),
            if (widget.showHomeButton && !widget.isHomePage)
              IconButton(
                icon: const Icon(Icons.home),
                onPressed: () {
                  context.push(Routes.yogaHome);
                },
              ),
            if (widget.showMenu)
              Builder(
                builder: (context) {
                  return IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () {
                      if (widget.onMenuPressed != null) {
                        widget.onMenuPressed!();
                        return;
                      }
                      AppDrawerOpener.open(context);
                    },
                  );
                },
              ),
          ],
        ),
      ),
    ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (Get.isRegistered<AppThemeController>()) {
      return Obx(() {
        Get.find<AppThemeController>().preference.value;
        final brightness = Theme.of(context).brightness;
        return _buildBar(context, brightness);
      });
    }
    return _buildBar(context, Theme.of(context).brightness);
  }

  Widget _buildCrownIconButton(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.rotate(
          angle: _shakeAnimation.value,
          child: child,
        );
      },
      child: IconButton(
        icon: Image.asset(
          'assets/icon/crown.png',
          width: 32,
          height: 32,
        ),
        onPressed: () {
          context.push(Routes.subscriptionPlan);
        },
      ),
    );
  }

  Widget _buildSubscriptionCrownAction(BuildContext context) {
    final onBar = HomeScreenTheme.primaryText(context);

    if (!Get.isRegistered<SubscriptionController>()) {
      return _buildCrownIconButton(context);
    }

    return Obx(() {
      final subscriptionController = Get.find<SubscriptionController>();
      final currentSub = subscriptionController.currentSubscription.value;
      final hasPlanFlag = currentSub?['has_plan'] == true;

      String? planName;
      if (hasPlanFlag && currentSub != null) {
        final sub = currentSub['subscription'] as Map<String, dynamic>?;
        final plan = sub?['plan'] as Map<String, dynamic>?;
        if (plan != null) {
          planName = plan['name'] as String?;
        }
      }

      if (planName == null && SubscriptionController.hasSubscription) {
        final b2cPlanName = Globals.sharedPreferences.getString('plan_name');
        final b2bPlanName =
            Globals.sharedPreferences.getString('b2b_plan_name');
        final hasB2BPlan =
            Globals.sharedPreferences.getBool('b2b_has_subscription') ?? false;
        final hasB2CPlan =
            Globals.sharedPreferences.getBool('has_subscription') ?? false;

        planName = (hasB2BPlan && b2bPlanName?.isNotEmpty == true)
            ? b2bPlanName
            : (hasB2CPlan && b2cPlanName?.isNotEmpty == true
                ? b2cPlanName
                : null);
      }

      if (planName != null) {
        return TextButton.icon(
          onPressed: () {
            context.push(Routes.subscriptionPlan);
          },
          icon: Icon(Icons.workspace_premium, color: onBar, size: 20),
          label: Text(
            planName,
            style: GoogleFonts.poppins(
              color: onBar,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }

      return _buildCrownIconButton(context);
    });
  }
}
