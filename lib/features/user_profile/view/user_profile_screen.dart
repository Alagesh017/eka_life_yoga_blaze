import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/custom_appbar.dart';
import '../../../widgets/feedback/eka_toast.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_status.dart';
import '../controllers/user_profile_controller.dart';
import '../controllers/user_profile_page_controller.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_body.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final UserProfileController _profile;
  late final UserProfilePageController _page;
  late final ProfileBodyController _form;

  @override
  void initState() {
    super.initState();
    ensureUserProfilePageControllers();
    _profile = Get.find<UserProfileController>();
    _page = Get.find<UserProfilePageController>();
    _form = Get.find<ProfileBodyController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _page.bootstrap(_profile);
    });
  }

  String _profileImage() {
    final g = _page.gender.value.toLowerCase().trim();
    if (g == 'male' || g == 'm' || g == '1') {
      return 'assets/male_profile.jpg';
    }
    if (g == 'female' || g == 'f' || g == '2' || g == '0') {
      return 'assets/female_profile.jpg';
    }
    return 'assets/images/womenavatar.png';
  }

  Future<void> _copy(String label, String? value) async {
    if (value == null || value.trim().isEmpty) {
      EkaToast.show(context, message: 'No $label to copy', type: EkaToastType.warning);
      return;
    }
    await Clipboard.setData(ClipboardData(text: value.trim()));
    if (!mounted) return;
    EkaToast.show(context, message: '$label copied', type: EkaToastType.success);
  }

  Future<void> _save() async {
    final valid = _form.validateAndSave(_page.isEditing.value);
    if (!valid) {
      EkaToast.show(
        context,
        message: 'Please fix the highlighted fields',
        type: EkaToastType.warning,
      );
      return;
    }
    final changes = _form.collectChanges();
    if (changes.isEmpty) {
      _page.isEditing.value = false;
      EkaToast.show(context, message: 'No changes to update', type: EkaToastType.info);
      return;
    }

    final res = await _profile.updateUserProfile(changes);
    if (res['status'] == 'success') {
      if (mounted) {
        EkaToast.show(context, message: 'Profile updated', type: EkaToastType.success);
        _page.isEditing.value = false;
      }
    } else if (mounted) {
      EkaToast.show(
        context,
        message: res['error']?.toString() ?? 'Update failed',
        type: EkaToastType.error,
      );
    }
  }

  void _startEdit() => _page.isEditing.value = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeScreenTheme.pageBackground(context),
      bottomNavigationBar: Obx(() {
        if (_page.isEditing.value) return const SizedBox.shrink();
        if (!ProfileCompletionStatus.isProfileIncomplete()) {
          return const SizedBox.shrink();
        }
        return SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () {
                ProfileCompletionNavigation.beginWizardFromStart();
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Complete profile',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }),
      appBar: CustomAppBar(
        title: 'My Profile',
        showMenu: false,
        showHomeButton: false,
        showBackButton: true,
        customActions: [
          Obx(() {
            final loading =
                _page.booting.value || _profile.isLoading.value;
            final hasData = _profile.userData.value != null;
            if (loading || !hasData) return const SizedBox.shrink();
            if (_page.isEditing.value) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Cancel',
                    onPressed: () => _page.cancelEdit(
                      _form,
                      _profile.userData.value,
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  IconButton(
                    tooltip: 'Save',
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded),
                    color: AppColors.primaryColor,
                  ),
                ],
              );
            }
            return IconButton(
              tooltip: 'Edit profile',
              onPressed: _startEdit,
              icon: const Icon(Icons.edit_rounded),
            );
          }),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _profile.fetchUser(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FeatureSafeBody(
        child: Obx(() {
          final loading = _page.booting.value || _profile.isLoading.value;
          final error = _profile.errorMessage.value;
          final data = _profile.userData.value;

          if (loading && data == null) {
            return _buildShimmer(context);
          }

          return RefreshIndicator(
            color: AppColors.primaryColor,
            onRefresh: _profile.fetchUser,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: error != null && data == null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: HomeScreenTheme.bodyText(context),
                        ),
                      ),
                    )
                  : data == null
                      ? Padding(
                          padding: const EdgeInsets.only(top: 48),
                          child: Text(
                            'No user data available.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: HomeScreenTheme.bodyText(context),
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            Obx(
                              () => ProfileAvatar(
                                imageAsset: _profileImage(),
                                radius: 44,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ProfileBody(
                              controller: _form,
                              userData: data,
                              isEditing: _page.isEditing.value,
                              formatDob: _profile.formatDob,
                              displayName: resolveDisplayName(data),
                              copyEmail: () => _copy(
                                'Email',
                                data['user_id']?.toString() ??
                                    data['email']?.toString(),
                              ),
                              copyPhone: () => _copy(
                                'Phone',
                                data['phone_number']?.toString(),
                              ),
                            ),
                          ],
                        ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildShimmer(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Shimmer.fromColors(
        baseColor: HomeScreenTheme.shimmerBase(context),
        highlightColor: HomeScreenTheme.shimmerHighlight(context),
        child: Column(
          children: [
            const CircleAvatar(radius: 48),
            const SizedBox(height: 48),
            Container(
              height: 360,
              decoration: BoxDecoration(
                color: HomeScreenTheme.cardSurface(context),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}