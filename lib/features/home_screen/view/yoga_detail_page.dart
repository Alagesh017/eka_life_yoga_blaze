// ignore_for_file: library_private_types_in_public_api, prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/core/config/globals.dart';
import '../../../styles/themes/app_colors.dart';
import 'helpers/home_screen_theme.dart';
import '../../../widgets/drawer/view/drawer_view.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import 'helpers/yoga_pose_routine_start_guard.dart';
import '../../yoga/yoga_sequence/yoga_sequence_config.dart';
import '../../yoga/yoga_page/controller/yoga_controller.dart';
import '../controller/yoga_detail_controller.dart';
import '../widgets/yoga_detail/media_display.dart';
import '../widgets/yoga_detail/yoga_info.dart';
import '../widgets/yoga_detail/animated_start_button.dart';
class YogaDetailPage extends StatelessWidget {
  final String yogaName;
  final String? nextYogaName;
  final List<String> allYogaNames;
  final int? routineId;
  final int? yogaId;
  final int? yogaCodeId;
  final int? categoryId;
  final int? sets;
  final int? seconds;
  final int initialYogaIndex;

  YogaDetailPage({
    super.key,
    required this.yogaName,
    this.nextYogaName,
    required this.allYogaNames,
    this.routineId,
    this.yogaId,
    this.yogaCodeId,
    this.categoryId,
    this.sets,
    this.seconds,
    this.initialYogaIndex = 0,
  });
  late final YogaController yogaController = Get.isRegistered<YogaController>()
      ? Get.find<YogaController>()
      : Get.put(YogaController());
  late final YogaDetailController controller =
      Get.put(YogaDetailController(), tag: _tag);
  late final _YogaDetailPageViewController vc =
      Get.put(_YogaDetailPageViewController(), tag: _tag);
  late final String _tag = '$yogaName-${routineId ?? 0}-$initialYogaIndex';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const String _kImageBase =
      'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

  void _ensureInitialized(BuildContext context) {
    if (vc.isInitialized.value) return;
    vc.isInitialized.value = true;
    controller.fetchYogaDetails(yogaName, yogaId: yogaId);
    vc.scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prefs = Globals.sharedPreferences;
      final hasShown =
          prefs.getBool('yoga_instruction_shown_this_session') ?? false;
      if (!hasShown && context.mounted) {
        _showYogaInstructionPopup(context);
        prefs.setBool('yoga_instruction_shown_this_session', true);
      }
    });
  }

  Future<void> _showYogaInstructionPopup(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                HomeScreenTheme.cardSurface(context),
                HomeScreenTheme.accentSurface(context),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.teal700.withValues(alpha: 0.2),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title with icon
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.teal700.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.tips_and_updates_rounded,
                        color: AppColors.teal700,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'Yoga Environment Tip',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.teal900,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Instruction text with icon
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: Opacity(
                        opacity: value.clamp(0.0, 1.0),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.teal700.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.teal200.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.elasticOut,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: child,
                            );
                          },
                          child: const Icon(
                            Icons.lightbulb_outline_rounded,
                            color: AppColors.teal700,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: HomeScreenTheme.mutedText(context),
                                height: 1.6,
                              ),
                              children: [
                                const TextSpan(
                                  text: 'For best results, ensure ',
                                ),
                                TextSpan(
                                  text: 'only one person',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.deepOrange,
                                    decoration: TextDecoration.underline,
                                    decorationColor: AppColors.deepOrange,
                                    decorationThickness: 2,
                                  ),
                                ),
                                const TextSpan(
                                  text: ' is in the frame with a ',
                                ),
                                TextSpan(
                                  text: 'plain background',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.teal700,
                                  ),
                                ),
                                const TextSpan(
                                  text: ' for better performance:',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Image with shimmer effect
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.teal300.withValues(alpha: 0.6),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.teal700.withValues(alpha: 0.15),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      'assets/plain_yoga.png',
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        debugPrint('Error loading image: $error');
                        return Container(
                          height: 220,
                          width: double.infinity,
                          color: AppColors.grey100,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.image_not_supported_outlined,
                                size: 48,
                                color: AppColors.grey400,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Image not found',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: HomeScreenTheme.mutedText(context),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Close button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryButtonColor,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      'Got it!',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onScroll() {
    try {
      if (!vc.isVideoExpanded.value || vc.videoKey.currentContext == null) {
        vc.showMiniPlayer.value = false;
        return;
      }
      final box = vc.videoKey.currentContext!.findRenderObject() as RenderBox;
      final pos = box.localToGlobal(Offset.zero);
      final bottom = pos.dy + box.size.height;
      const threshold = kToolbarHeight + 80;
      final shouldShow = bottom < threshold;
      vc.showMiniPlayer.value = shouldShow;
    } catch (e) {
      // ignore errors during rapid scroll/layout changes
    }
  }

  void _openEndDrawer() {
    final state = _scaffoldKey.currentState;
    if (state == null) return;
    if (state.hasEndDrawer) {
      state.openEndDrawer();
    }
  }

  Future<void> _tearDownVideoAndPageState() async {
    final hasDetail = Get.isRegistered<YogaDetailController>(tag: _tag);
    final hasVc = Get.isRegistered<_YogaDetailPageViewController>(tag: _tag);
    if (!hasDetail && !hasVc) return;

    if (hasVc) {
      try {
        Get.find<_YogaDetailPageViewController>(tag: _tag)
            .scrollController
            .removeListener(_onScroll);
      } catch (_) {}
    }

    if (hasDetail) {
      try {
        final detail = Get.find<YogaDetailController>(tag: _tag);
        final videoCtrl = detail.videoController.value;
        if (videoCtrl != null && detail.isPlaying.value) {
          await videoCtrl.pause();
          detail.isPlaying.value = false;
        }
        detail.releaseVideoPlayer();
        if (hasVc) {
          final pageVc = Get.find<_YogaDetailPageViewController>(tag: _tag);
          pageVc.showMiniPlayer.value = false;
          pageVc.isVideoExpanded.value = false;
        }
      } catch (_) {}
    }

  }

  Future<void> _handleLeavePage(BuildContext context) async {
    await _tearDownVideoAndPageState();
    if (!context.mounted) return;
    try {
      // Only attempt pop if this page's route is still active in the navigator.
      // Using try/catch as a final safety net because during rapid/multi-level
      // pops (e.g. camera exit popUntil), context.mounted can pass briefly but
      // Navigator.of(context) can still throw "scope != null" when the route
      // has already been removed from the tree.
      final route = ModalRoute.of(context);
      if (route == null || !route.isActive || route.isCurrent == false) {
        return;
      }
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        await navigator.maybePop();
      }
    } catch (_) {
      // Silently swallow any navigator-related errors during teardown/navigation
      // since this code is only a fallback safety-net for returning to the
      // routine cards page; the main flow should already handle navigation.
    }
  }

  Widget _buildCenteredVideoPlayPauseControl() {
    return Obx(() {
      final isPlaying = controller.isPlaying.value;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            final vctrl = controller.videoController.value;
            final initialized = controller.isVideoInitialized.value;
            if (vctrl == null || !initialized) {
              controller.initializeAndPlayVideo(autoPlay: true);
            } else {
              controller.toggleVideoPlayPause();
            }
          },
          child: Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.black.withValues(
                alpha: isPlaying ? 0.45 : 0.55,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.25),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 36,
              color: AppColors.white,
            ),
          ),
        ),
      );
    });
  }

  String _poseImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.toString().trim().isEmpty) {
      return '';
    }
    return '$_kImageBase$imagePath';
  }

  Widget _buildSlimHeader(
    BuildContext context, {
    required String title,
    required VoidCallback onTips,
    required VoidCallback onOpenDrawer,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Row(
        children: [
          _YogaHeaderIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => _handleLeavePage(context),
            onGradient: true,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: HomeScreenTheme.headerOnGradient(context),
                letterSpacing: -0.2,
              ),
            ),
          ),
          _YogaHeaderIconButton(
            icon: Icons.lightbulb_outline_rounded,
            onTap: onTips,
            onGradient: true,
          ),
          const SizedBox(width: 4),
          _YogaHeaderIconButton(
            icon: Icons.menu_rounded,
            onTap: onOpenDrawer,
            onGradient: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSessionChips(BuildContext context, Map<String, dynamic> data) {
    final chipSets = sets ?? (data['sets'] as int?);
    final chipSeconds = seconds ?? (data['seconds'] as int?);
    if (chipSets == null && chipSeconds == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          if (chipSets != null)
            _SessionChip(
              icon: Icons.repeat_rounded,
              label: '$chipSets sets',
            ),
          if (chipSeconds != null)
            _SessionChip(
              icon: Icons.timer_outlined,
              label: '${chipSeconds}s hold',
            ),
        ],
      ),
    );
  }

  Widget _buildPoseStudioFrame(BuildContext context, String imageUrl) {
    final isDark = HomeScreenTheme.isDark(context);
    final outerBg =
        isDark ? const Color(0xFF252525) : const Color(0xFFE8ECF0);
    final innerBg = isDark ? const Color(0xFFFAFAFA) : AppColors.white;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: HomeScreenTheme.border(context),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: HomeScreenTheme.cardShadow(context),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: outerBg,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: innerBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? AppColors.white.withValues(alpha: 0.08)
                      : AppColors.black.withValues(alpha: 0.06),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Image.network(
                  imageUrl,
                  height: 248,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return SizedBox(
                      height: 248,
                      child: Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            color: AppColors.primaryColor,
                            strokeWidth: 2.5,
                            value: progress.expectedTotalBytes != null
                                ? progress.cumulativeBytesLoaded /
                                    progress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return SizedBox(
                      height: 248,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            color: HomeScreenTheme.mutedText(context),
                            size: 48,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Pose image unavailable',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: HomeScreenTheme.mutedText(context),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleVideoSection(BuildContext context) async {
    if (vc.isVideoExpanded.value) {
      final videoCtrl = controller.videoController.value;
      if (videoCtrl != null && controller.isPlaying.value) {
        await videoCtrl.pause();
        controller.isPlaying.value = false;
      }
      controller.releaseVideoPlayer();
      vc.showMiniPlayer.value = false;
      vc.isVideoExpanded.value = false;
      return;
    }

    vc.isVideoExpanded.value = true;
    await controller.prepareVideoForDisplay();
    if (!context.mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = vc.videoKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Widget _buildVideoToggleButton(BuildContext context) {
    return Obx(() {
      final expanded = vc.isVideoExpanded.value;
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Material(
          color: HomeScreenTheme.cardSurface(context),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: HomeScreenTheme.border(context)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _toggleVideoSection(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Demonstration video',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: HomeScreenTheme.bodyText(context),
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 28,
                    color: HomeScreenTheme.detailPrimary(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildMediaCard(
    BuildContext context, {
    required Widget child,
    GlobalKey? key,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeScreenTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: HomeScreenTheme.cardShadow(context),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: HomeScreenTheme.cardSurface(context),
          child: Container(key: key, child: child),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _ensureInitialized(context);
    final screenHeight = MediaQuery.sizeOf(context).height;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          _tearDownVideoAndPageState();
        }
      },
      child: Scaffold(
      key: _scaffoldKey,
      backgroundColor: HomeScreenTheme.pageBackground(context),
      endDrawer: CustomDrawer(),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: HomeScreenTheme.heroPageGradient(context),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Obx(() {
              final data = controller.yogaData.value;
              final loadError = controller.detailsLoadError.value;
              final headerTitle =
                  (data?['title'] as String?)?.trim().isNotEmpty == true
                      ? data!['title'] as String
                      : yogaName;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSlimHeader(
                    context,
                    title: headerTitle,
                    onTips: () => _showYogaInstructionPopup(context),
                    onOpenDrawer: _openEndDrawer,
                  ),
                  Expanded(
                    child: loadError != null && data == null
                        ? _YogaDetailsErrorState(
                            message: loadError,
                            onRetry: () => controller.fetchYogaDetails(
                              yogaName,
                              yogaId: yogaId,
                            ),
                          )
                        : data == null
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const CircularProgressIndicator(
                                      color: AppColors.primaryColor,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Loading pose details…',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: HomeScreenTheme.mutedText(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Stack(
                                children: [
                                  SingleChildScrollView(
                                    controller: vc.scrollController,
                                    physics: const BouncingScrollPhysics(),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        4,
                                        20,
                                        0,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (data['imagePath'] != null)
                                            _buildPoseStudioFrame(
                                              context,
                                              _poseImageUrl(
                                                data['imagePath'] as String?,
                                              ),
                                            ),
                                          _buildSessionChips(context, data),
                                          YogaInfo(
                                            controllerTag: _tag,
                                            showTitle: false,
                                          ),
                                          if (data['videoPath'] != null)
                                            _buildVideoToggleButton(context),
                                          if (data['videoPath'] != null)
                                            Obx(() {
                                              final expanded =
                                                  vc.isVideoExpanded.value;
                                              return AnimatedSize(
                                                duration: const Duration(
                                                  milliseconds: 280,
                                                ),
                                                curve: Curves.easeInOut,
                                                alignment: Alignment.topCenter,
                                                child: expanded
                                                    ? Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 12,
                                                ),
                                                child: Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    _buildMediaCard(
                                                      context,
                                                      key: vc.videoKey,
                                                      child: MediaDisplay(
                                                        controllerTag: _tag,
                                                      ),
                                                    ),
                                                    Center(
                                                      child:
                                                          _buildCenteredVideoPlayPauseControl(),
                                                    ),
                                                  ],
                                                ),
                                              )
                                                    : const SizedBox.shrink(),
                                              );
                                            }),
                                          SizedBox(
                                            height: AnimatedStartButton
                                                    .reservedHeight(context) +
                                                24,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    left: 0,
                                    right: 0,
                                    child: SafeArea(
                                      top: false,
                                      child: Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              HomeScreenTheme.bottomFadeColor(
                                                context,
                                              ).withValues(alpha: 0),
                                              HomeScreenTheme.bottomFadeColor(
                                                context,
                                              ).withValues(alpha: 0.94),
                                              HomeScreenTheme.bottomFadeColor(
                                                context,
                                              ),
                                            ],
                                            stops: const [0.0, 0.45, 1.0],
                                          ),
                                        ),
                                        padding: const EdgeInsets.fromLTRB(
                                          20,
                                          20,
                                          20,
                                          12,
                                        ),
                                        child: AnimatedStartButton(
                                          onPressed: () async {
                                            final videoCtrl = controller
                                                .videoController.value;
                                            if (videoCtrl != null &&
                                                controller.isPlaying.value) {
                                              await videoCtrl.pause();
                                              controller.isPlaying.value =
                                                  false;
                                            }
                                            if (!context.mounted) return;

                                            final poseData =
                                                controller.yogaData.value;
                                            if (poseData != null) {
                                              final sequenceConfig =
                                                  YogaSequenceConfig
                                                      .fromYogaMap(poseData);
                                              var imageUrl = _poseImageUrl(
                                                poseData['imagePath']
                                                    as String?,
                                              );
                                              if (sequenceConfig.isSequence) {
                                                final step1File = sequenceConfig
                                                    .imageFileForStepIndex(0);
                                                if (step1File != null &&
                                                    step1File.isNotEmpty) {
                                                  imageUrl =
                                                      _poseImageUrl(step1File);
                                                }
                                              }
                                              final metValue =
                                                  (poseData['met_value']
                                                              as num?)
                                                          ?.toDouble() ??
                                                      3.0;
                                              final poseSets = sets ??
                                                  (poseData['sets'] as int?) ??
                                                  3;
                                              final poseSeconds = seconds ??
                                                  (poseData['seconds']
                                                      as int?) ??
                                                  20;

                                              if (routineId != null) {
                                                final allowed =
                                                    await YogaPoseRoutineStartGuard
                                                        .ensureCanStart(
                                                  context: context,
                                                  routineId: routineId!,
                                                  scheduledPose:
                                                      YogaPoseRoutineStartGuard
                                                          .scheduledPoseFromDetail(
                                                    yogaId: yogaId,
                                                    sets: poseSets,
                                                    seconds: poseSeconds,
                                                    yogaName: poseData['title']
                                                        as String?,
                                                    categoryId: categoryId,
                                                    yogaCodeId: yogaCodeId,
                                                  ),
                                                );
                                                if (!allowed || !context.mounted) {
                                                  return;
                                                }
                                              }

                                              await launchYogaCamera(
                                                YogaExerciseLaunchArgs(
                                                  title: poseData['title'],
                                                  imgPath: imageUrl,
                                                  metValue: metValue,
                                                  allYogaNames: allYogaNames,
                                                  routineId: routineId,
                                                  yogaId: yogaId,
                                                  yogaCodeId: yogaCodeId ??
                                                      (poseData['yoga_code_id']
                                                          as int?) ??
                                                      yogaId,
                                                  categoryId: categoryId,
                                                  sets: poseSets,
                                                  seconds: poseSeconds,
                                                  initialYogaIndex:
                                                      initialYogaIndex,
                                                  sequenceConfig:
                                                      sequenceConfig,
                                                ),
                                                context,
                                              );
                                              // Safety-net fallback only: when launched from a routine,
                                              // if we somehow arrive back at this detail page instead of
                                              // skipping directly to the routine cards page (e.g. alternate
                                              // entry point missing route names), auto-close this page.
                                              // Standard routine flow does not reach this code because
                                              // camera exit uses popUntil which removes this detail page
                                              // first (so context is no longer mounted).
                                              if (routineId != null && context.mounted) {
                                                _handleLeavePage(context);
                                              }
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: AnimatedStartButton.reservedHeight(
                                          context,
                                        ) +
                                        12,
                                    right: 20,
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      child: vc.showMiniPlayer.value &&
                                              vc.isVideoExpanded.value
                                          ? GestureDetector(
                                              onTap: () {
                                                if (vc.videoKey.currentContext !=
                                                    null) {
                                                  Scrollable.ensureVisible(
                                                    vc.videoKey.currentContext!,
                                                    duration: const Duration(
                                                      milliseconds: 420,
                                                    ),
                                                    curve: Curves.easeInOut,
                                                  );
                                                }
                                              },
                                              child: Card(
                                                elevation: 4,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  side: BorderSide(
                                                    color: HomeScreenTheme.border(
                                                      context,
                                                    ),
                                                  ),
                                                ),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                                  constraints:
                                                      const BoxConstraints(
                                                    maxWidth: 260,
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                        child: ColoredBox(
                                                          color: AppColors.white,
                                                          child: Image.network(
                                                            _poseImageUrl(
                                                              controller
                                                                      .yogaData
                                                                      .value?[
                                                                  'imagePath']
                                                                  as String?,
                                                            ),
                                                            width: 52,
                                                            height: 52,
                                                            fit: BoxFit.contain,
                                                            errorBuilder: (
                                                              context,
                                                              error,
                                                              stackTrace,
                                                            ) {
                                                              return Container(
                                                                width: 52,
                                                                height: 52,
                                                                color: AppColors
                                                                    .grey100,
                                                                child:
                                                                    const Icon(
                                                                  Icons
                                                                      .play_circle_fill,
                                                                  color: AppColors
                                                                      .grey400,
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                              controller
                                                                      .yogaData
                                                                      .value?[
                                                                  'title'] ??
                                                                  '',
                                                              style: GoogleFonts
                                                                  .poppins(
                                                                fontSize: 13,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                            const SizedBox(
                                                              height: 4,
                                                            ),
                                                            Text(
                                                              'Tap to view video',
                                                              style: GoogleFonts
                                                                  .openSans(
                                                                fontSize: 12,
                                                                color:
                                                                    HomeScreenTheme
                                                                        .mutedText(
                                                                  context,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Obx(() {
                                                        final isPlaying =
                                                            controller
                                                                .isPlaying
                                                                .value;
                                                        return IconButton(
                                                          icon: Icon(
                                                            isPlaying
                                                                ? Icons
                                                                    .pause_circle_filled
                                                                : Icons
                                                                    .play_circle_fill,
                                                            color: AppColors
                                                                .teal700,
                                                          ),
                                                          onPressed: () {
                                                            final vctrl =
                                                                controller
                                                                    .videoController
                                                                    .value;
                                                            final initialized =
                                                                controller
                                                                    .isVideoInitialized
                                                                    .value;
                                                            if (vctrl == null ||
                                                                !initialized) {
                                                              controller
                                                                  .initializeAndPlayVideo(
                                                                autoPlay: true,
                                                              );
                                                            } else {
                                                              controller
                                                                  .toggleVideoPlayPause();
                                                            }
                                                          },
                                                        );
                                                      }),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
      ),
    );
  }
}

class _YogaHeaderIconButton extends StatelessWidget {
  const _YogaHeaderIconButton({
    required this.icon,
    required this.onTap,
    this.onGradient = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        splashColor: AppColors.white.withValues(alpha: 0.2),
        highlightColor: AppColors.white.withValues(alpha: 0.12),
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: onGradient
                ? HomeScreenTheme.headerButtonFill(context)
                : HomeScreenTheme.cardSurface(context),
            shape: BoxShape.circle,
            border: onGradient
                ? null
                : Border.all(color: HomeScreenTheme.border(context)),
          ),
          child: Icon(
            icon,
            size: 22,
            color: onGradient
                ? HomeScreenTheme.headerOnGradient(context)
                : HomeScreenTheme.bodyText(context),
          ),
        ),
      ),
    );
  }
}

class _SessionChip extends StatelessWidget {
  const _SessionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeScreenTheme.border(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: HomeScreenTheme.detailPrimary(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: HomeScreenTheme.bodyText(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _YogaDetailsErrorState extends StatelessWidget {
  const _YogaDetailsErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: HomeScreenTheme.mutedText(context),
            ),
            const SizedBox(height: 16),
            Text(
              'Could not load yoga',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: HomeScreenTheme.primaryText(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: HomeScreenTheme.mutedText(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YogaDetailPageViewController extends GetxController {
  final ScrollController scrollController = ScrollController();
  final GlobalKey videoKey = GlobalKey();
  final RxBool showMiniPlayer = false.obs;
  final RxBool isVideoExpanded = false.obs;
  final RxBool isInitialized = false.obs;

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }
}
