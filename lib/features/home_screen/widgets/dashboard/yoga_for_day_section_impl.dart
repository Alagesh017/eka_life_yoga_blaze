// ignore_for_file: use_build_context_synchronously, unnecessary_string_interpolations, use_super_parameters

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../app/core/auth/session_auth_gate.dart';
import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/core/config/env_config.dart';
import '../../../../app/core/config/product_ui_config.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../../yoga/camera_view/services/routine_progress_service.dart';
import '../../controller/routinedetail_controller.dart';
import '../../view/helpers/routine_today_progress_helper.dart';
import '../../view/yoga_detail_page.dart';

// ignore: must_be_immutable
class YogaForDaySection extends StatelessWidget {
  final int routineId;
  final String dayKey;
  final bool enabled;
  final String? userId;

  YogaForDaySection({
    super.key,
    required this.routineId,
    required this.dayKey,
    required this.enabled,
    this.userId,
  });
  final RxInt _refreshTick = 0.obs;
  BuildContext? _context;
  bool get mounted => true;
  BuildContext get context => _context!;
  void setState(VoidCallback fn) {
    fn();
    _refreshTick.value++;
  }

  YogaForDaySection get widget => this;
  static const Color primaryColor = AppColors.teal800;
  static const Color cardBg = AppColors.white;
  static const Color chipBg = AppColors.lightblue;

  // Use imageBaseUrl from EnvConfig instead of hardcoded value
  String get kBlobBase => EnvConfig.imageBaseUrl.isNotEmpty
      ? '${EnvConfig.imageBaseUrl}/'
      : 'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

  // Short format for progress badge
  String _formatTotalHoldTimeShort(int totalSeconds) {
    if (totalSeconds <= 0) return '0s';

    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;

    if (minutes > 0 && seconds > 0) {
      return '${minutes}m ${seconds}s';
    } else if (minutes > 0) {
      return '${minutes}m';
    } else {
      return '${seconds}s';
    }
  }

  late String _tag;
  late final RoutineDetailController _controller;

  // Use a resolved day key that matches the routine's ordinal slot
  // e.g., ISO 5 (Fri) -> "day 3" when userDayPrefs = [1,3,5]
  late String _resolvedDayKey;

  final RxSet<int> _expanded = <int>{}.obs;

  // Progress tracking
  Map<String, dynamic>? _progressData;
  bool _isLoadingProgress = true;
  Set<int> _completedYogaIds = {};
  DateTime? _lastProgressFetch;

  bool _initialized = false;
  void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    // Use widget.dayKey directly - it's already correctly mapped by _dayKeyFromIsoWithSchedule
    _resolvedDayKey = widget.dayKey;

    _tag = 'home-${widget.routineId}-$_resolvedDayKey';

    // Check if controller already exists before creating new one
    if (Get.isRegistered<RoutineDetailController>(tag: _tag)) {
      _controller = Get.find<RoutineDetailController>(tag: _tag);
    } else {
      _controller = Get.put(
        RoutineDetailController(
          widget.routineId,
          selectedDayKey: _resolvedDayKey,
          userId: widget.userId,
        ),
        tag: _tag,
      );
    }

    _fetchProgressData();
  }

  Future<void> _fetchProgressData() async {
    if (widget.userId == null || widget.userId!.isEmpty) {
      setState(() => _isLoadingProgress = false);
      return;
    }

    // If this day is not the current enabled day, do not compute today's
    // completed markers here. Completed highlighting should only appear
    // under the "Today's Yoga" section (widget.enabled == true).
    if (!widget.enabled) {
      if (mounted) {
        setState(() {
          _progressData = null;
          _completedYogaIds = <int>{};
          _isLoadingProgress = false;
          _lastProgressFetch = DateTime.now();
        });
      }
      return;
    }

    if (_lastProgressFetch != null &&
        DateTime.now().difference(_lastProgressFetch!) <
            const Duration(seconds: 10)) {
      return;
    }

    try {
      await SessionAuthGate.ensureFreshAccessToken();
      final progressService = Get.find<RoutineProgressService>();

      // Request per-set records for today. The backend route added:
      // GET /routine_progress/<user_id>/<routine_id>/records?date=YYYY-MM-DD
      final todayStr = TimezoneUtils.localDateString();

      final data = await progressService.getRoutineRecords(
        widget.userId!,
        widget.routineId,
        date: todayStr,
        tz: TimezoneUtils.deviceTz(),
      );

      // Parse new backend response structure
      final yogas =
          List<Map<String, dynamic>>.from(data['yogas'] as List? ?? []);

      // Build a map of yoga data keyed by yoga_id
      final Map<int, Map<String, dynamic>> yogaMap = {};
      for (final yoga in yogas) {
        final int? yid = yoga['yoga_id'] as int?;
        if (yid != null) yogaMap[yid] = Map<String, dynamic>.from(yoga);
      }

      // Determine completed yoga IDs based on is_completed flag
      final Set<int> completedIds = <int>{};

      for (final item in _controller.yogaNames) {
        final int? yogaId = item['yoga_id'] as int?;
        if (yogaId == null) continue;

        // Check if backend provided data for this yoga
        final yogaData = yogaMap[yogaId];
        if (yogaData != null) {
          final bool isCompleted = yogaData['is_completed'] as bool? ?? false;
          if (isCompleted) {
            completedIds.add(yogaId);
          } else {}
        }
      }

      if (mounted) {
        setState(() {
          _progressData = data;
          _completedYogaIds = completedIds;
          _isLoadingProgress = false;
          _lastProgressFetch = DateTime.now();
        });
      }
    } on TimeoutException {
      // First-paint must not block on a flaky network. Drop the spinner
      // immediately on timeout — the user will pull-to-refresh or the next
      // app resume will retry.
      if (mounted) {
        setState(() => _isLoadingProgress = false);
      }
    } catch (e) {
      // Same as above — never sit on a shimmer when the backend can't be
      // reached. We previously retried once after a 500ms wait which
      // doubled the perceived latency to ~8.5s on an unreachable backend.
      if (mounted) {
        setState(() => _isLoadingProgress = false);
      }
      debugPrint('[YogaForDaySection] progress fetch failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    _context = context;
    _ensureInitialized();
    final tileTheme = ExpansionTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      collapsedShape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: cardBg,
      collapsedBackgroundColor: cardBg,
      textColor: AppColors.black90,
      collapsedTextColor: AppColors.black90,
      iconColor: primaryColor,
      collapsedIconColor: primaryColor,
      childrenPadding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    );

    // Wrap in Obx to make the UI reactive to controller state changes
    return Obx(() {
      _refreshTick.value;
      // Check loading/error state
      final isLoading = _controller.isLoading.value;
      final errorMsg = _controller.errorMessage.value;

      if (isLoading) {
        return _buildYogaListShimmer();
      }

      if (errorMsg.isNotEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            errorMsg,
            style: const TextStyle(color: AppColors.redAccent),
            textAlign: TextAlign.center,
          ),
        );
      }

      if (_controller.yogaNames.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'No yoga poses available for $_resolvedDayKey.',
            style: const TextStyle(fontSize: 14, color: AppColors.grey),
            textAlign: TextAlign.center,
          ),
        );
      }

      // Daily Progress Header
      final totalYogas = _controller.yogaNames.length;
      final completedToday = _completedYogaIds.length;
      final progressPercentage =
          totalYogas > 0 ? (completedToday / totalYogas * 100) : 0.0;

      return Column(
        children: [
          // Enhanced Progress Summary Card with shimmer loading state
          if (_isLoadingProgress && widget.enabled)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Shimmer.fromColors(
                baseColor: const Color(0xFF00897B).withValues(alpha: 0.3),
                highlightColor: AppColors.white.withValues(alpha: 0.6),
                period: const Duration(milliseconds: 1500),
                child: Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: AppColors.grey,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          // Enhanced Progress Summary Card
          if (!_isLoadingProgress && widget.enabled)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: progressPercentage == 100
                      ? [
                          AppColors.green.withValues(alpha: 0.95),
                          AppColors.green.withValues(alpha: 0.75)
                        ]
                      : [
                          const Color(0xFF00897B),
                          const Color(0xFF00695C),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: (progressPercentage == 100
                            ? AppColors.green
                            : const Color(0xFF00897B))
                        .withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Decorative circles
                  Positioned(
                    top: -30,
                    right: -30,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -20,
                    left: -20,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  // Content
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    progressPercentage == 100
                                        ? Icons.emoji_events_rounded
                                        : Icons.self_improvement_rounded,
                                    color: AppColors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Today\'s Progress',
                                      style: GoogleFonts.poppins(
                                        color: AppColors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    Text(
                                      '${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}',
                                      style: GoogleFonts.poppins(
                                        color: AppColors.white
                                            .withValues(alpha: 0.7),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(25),
                                border: Border.all(
                                  color: AppColors.white.withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (progressPercentage == 100)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 6),
                                      child: Icon(Icons.check_circle_rounded,
                                          color: AppColors.white, size: 16),
                                    ),
                                  Text(
                                    '$completedToday',
                                    style: GoogleFonts.poppins(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    ' / $totalYogas',
                                    style: GoogleFonts.poppins(
                                      color: AppColors.white
                                          .withValues(alpha: 0.8),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Stack(
                          children: [
                            // Background track
                            Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            // Progress bar
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOutCubic,
                              height: 10,
                              width: MediaQuery.of(context).size.width *
                                  0.87 *
                                  (progressPercentage / 100),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: progressPercentage == 100
                                      ? [
                                          AppColors.white,
                                          AppColors.white.withValues(alpha: 0.9)
                                        ]
                                      : [
                                          AppColors.white,
                                          AppColors.white
                                              .withValues(alpha: 0.85)
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.white.withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                progressPercentage == 100
                                    ? '?? All done! Outstanding work!'
                                    : '${progressPercentage.toStringAsFixed(0)}% Complete ? Keep going!',
                                style: GoogleFonts.poppins(
                                  color: AppColors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            if (_progressData != null &&
                                (_progressData!['total_hold_time_today'] ?? 0) >
                                    0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color:
                                        AppColors.white.withValues(alpha: 0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      size: 14,
                                      color: AppColors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _formatTotalHoldTimeShort(_progressData![
                                              'total_hold_time_today'] ??
                                          0),
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        color: AppColors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Enhanced Helper text
          if (!_isLoadingProgress && widget.enabled && totalYogas > 0)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.teal800.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.teal800.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.teal800.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.spa_rounded,
                        size: 16, color: AppColors.teal800),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      progressPercentage < 50
                          ? 'Begin your journey to mindfulness and strength'
                          : progressPercentage < 100
                              ? 'You\'re doing great! Keep flowing with focus'
                              : 'Namaste! Your dedication shines bright today',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: AppColors.teal800.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Yoga List with smooth fade-in animation
          Opacity(
            opacity: widget.enabled ? 1.0 : 0.55,
            child: Theme(
              data: Theme.of(context).copyWith(expansionTileTheme: tileTheme),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _controller.yogaNames.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = _controller.yogaNames[index];
                  final String yoga = (item['yoga_name'] ?? '') as String;
                  final int sets = (item['sets'] as int?) ?? 1;
                  final int seconds = (item['seconds'] as int?) ?? 0;
                  final int? yogaId = item['yoga_id'] as int?;
                  final bool isCompleted =
                      yogaId != null && _completedYogaIds.contains(yogaId);

                  // Check is_available status
                  bool isAvailable = true;
                  String? poseImageUrl;
                  if (yogaId != null &&
                      _controller.yogaDetails.containsKey(yogaId)) {
                    final detail = _controller.yogaDetails[yogaId]!;
                    isAvailable = ProductUiConfig.planGatedContentAvailable(
                      detail['is_available'] as bool? ?? true,
                    );

                    final String? abs =
                        (detail['image_url'] as String?)?.trim();
                    if (abs != null && abs.isNotEmpty) {
                      poseImageUrl = abs;
                    } else {
                      final String? file =
                          (detail['imagePath'] as String?)?.trim() ??
                              (detail['image_path'] as String?)?.trim() ??
                              (detail['image'] as String?)?.trim();
                      if (file != null && file.isNotEmpty) {
                        // Remove leading slash if present to avoid double slashes
                        final cleanFile =
                            file.startsWith('/') ? file.substring(1) : file;
                        poseImageUrl = '$kBlobBase$cleanFile';
                      }
                    }
                  }

                  final isExpanded = _expanded.contains(index);

                  // Check if all sets are completed for this yoga
                  bool allSetsCompleted = false;
                  if (yogaId != null && _progressData != null) {
                    final yogas = List<Map<String, dynamic>>.from(
                        _progressData!['yogas'] as List? ?? []);
                    final yogaData = yogas.firstWhere(
                      (y) => y['yoga_id'] == yogaId,
                      orElse: () => {},
                    );

                    if (yogaData.isNotEmpty) {
                      final setsList = List<Map<String, dynamic>>.from(
                          yogaData['sets'] as List? ?? []);

                      // Debug: Check set completion status

                      // Check if we have data for all required sets by matching set_number
                      int completedCount = 0;
                      for (int setNum = 1; setNum <= sets; setNum++) {
                        // Find the set by set_number field
                        final setData = setsList.firstWhere(
                          (s) => (s['set_number'] as int?) == setNum,
                          orElse: () => {},
                        );

                        final isSetComplete = setData.isNotEmpty
                            ? (setData['is_set_completed'] as bool?) ?? false
                            : false;

                        if (isSetComplete) completedCount++;
                      }

                      allSetsCompleted = completedCount == sets;

                      if (allSetsCompleted) {}
                    }
                  }

                  final bool shouldGrayCard = isCompleted || allSetsCompleted || !isAvailable;

                  // Staggered fade-in animation wrapper
                  return TweenAnimationBuilder<double>(
                    key: ValueKey('anim-$yogaId-$index'),
                    duration: Duration(milliseconds: 400 + (index * 60)),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, animValue, _) {
                      return Transform.translate(
                        offset: Offset(0, 15 * (1 - animValue)),
                        child: Opacity(
                          opacity: animValue,
                          child: Stack(
                            children: [
                              Card(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                color: shouldGrayCard
                                    ? AppColors.grey200
                                    : isExpanded
                                        ? AppColors.grey.withValues(alpha: 0.50)
                                        : cardBg,
                                elevation: shouldGrayCard ? 1 : 2,
                                shadowColor: shouldGrayCard
                                    ? AppColors.grey.withValues(alpha: 0.18)
                                    : AppColors.black.withValues(alpha: 0.08),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: shouldGrayCard
                                      ? BorderSide(
                                          color: AppColors.grey400
                                              .withValues(alpha: 0.45),
                                          width: 1.5)
                                      : BorderSide(
                                          color: AppColors.grey
                                              .withValues(alpha: 0.1),
                                          width: 1),
                                ),
                                child: ExpansionTile(
                                  enabled: widget.enabled && isAvailable,
                                  initiallyExpanded: widget.enabled && isAvailable,
                                  onExpansionChanged: (open) {
                                    if (open) {
                                      _expanded.add(index);
                                    } else {
                                      _expanded.remove(index);
                                    }
                                  },
                                  leading: SizedBox(
                                    width: 60,
                                    height: 60,
                                    child: Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: poseImageUrl != null
                                              ? Image.network(
                                                  poseImageUrl,
                                                  width: 60,
                                                  height: 60,
                                                  fit: BoxFit.cover,
                                                  loadingBuilder: (context,
                                                      child, loadingProgress) {
                                                    if (loadingProgress ==
                                                        null) {
                                                      return child;
                                                    }
                                                    return Container(
                                                      color: primaryColor
                                                          .withValues(
                                                              alpha: 0.1),
                                                      child: Center(
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: primaryColor,
                                                          value: loadingProgress
                                                                      .expectedTotalBytes !=
                                                                  null
                                                              ? loadingProgress
                                                                      .cumulativeBytesLoaded /
                                                                  loadingProgress
                                                                      .expectedTotalBytes!
                                                              : null,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                  errorBuilder: (context, error,
                                                      stackTrace) {
                                                    return Container(
                                                      color: primaryColor
                                                          .withValues(
                                                              alpha: 0.1),
                                                      child: const Icon(
                                                        Icons.self_improvement,
                                                        color: primaryColor,
                                                        size: 28,
                                                      ),
                                                    );
                                                  },
                                                )
                                              : Container(
                                                  color: primaryColor
                                                      .withValues(alpha: 0.1),
                                                  child: const Icon(
                                                    Icons.self_improvement,
                                                    color: primaryColor,
                                                    size: 28,
                                                  ),
                                                ),
                                        ),
                                        if (isCompleted)
                                          Positioned(
                                            // Keep the check inside the leading image bounds
                                            // to avoid visual clipping on small devices.
                                            top: 0,
                                            right: 0,
                                            child: Tooltip(
                                              message: 'Completed',
                                              child: Semantics(
                                                label: 'Completed pose',
                                                container: true,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.green,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: AppColors.white,
                                                      width: 2.5,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: AppColors.green
                                                            .withValues(
                                                                alpha: 0.35),
                                                        blurRadius: 6,
                                                        offset:
                                                            const Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: const Icon(
                                                    Icons.check_rounded,
                                                    color: AppColors.white,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          yoga
                                              .replaceAll('\u00A0', ' ')
                                              .replaceAll(
                                                  RegExp(
                                                      r'[^\x20-\x7E\u00C0-\u024F_]'),
                                                  ' ')
                                              .trim(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: shouldGrayCard
                                                ? AppColors.grey600
                                                : AppColors.black90,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Row(
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AppColors.teal800
                                                    .withValues(alpha: 0.1),
                                                AppColors.teal800
                                                    .withValues(alpha: 0.08),
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppColors.teal800
                                                  .withValues(alpha: 0.2),
                                              width: 1,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.repeat_rounded,
                                                size: 13,
                                                color: AppColors.teal800,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '$sets',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.teal800,
                                                ),
                                              ),
                                              Text(
                                                ' sets',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.teal800
                                                      .withValues(alpha: 0.7),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AppColors.orange
                                                    .withValues(alpha: 0.12),
                                                AppColors.orange
                                                    .withValues(alpha: 0.08),
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppColors.orange
                                                  .withValues(alpha: 0.25),
                                              width: 1,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.timer_outlined,
                                                size: 13,
                                                color: AppColors.orange,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${seconds > 0 ? '$seconds' : '-'}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.orange,
                                                ),
                                              ),
                                              Text(
                                                's',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.orange
                                                      .withValues(alpha: 0.7),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: widget.enabled
                                      ? AnimatedRotation(
                                          turns: isExpanded ? 0.5 : 0.0,
                                          duration:
                                              const Duration(milliseconds: 220),
                                          curve: Curves.easeInOutCubic,
                                          child: const Icon(Icons.expand_more,
                                              color: primaryColor),
                                        )
                                      : const Icon(Icons.lock_outline,
                                          color: AppColors.grey600),
                                  children: [
                                    AnimatedSize(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      curve: Curves.easeInOutCubic,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 50, right: 8),
                                        child: ListView.separated(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: sets,
                                          separatorBuilder: (_, __) =>
                                              const Divider(
                                                  color: AppColors.white70,
                                                  height: 10),
                                          itemBuilder: (context, sIdx) {
                                            final setNum = sIdx + 1;

                                            // Get progress data for this yoga and set
                                            Map<String, dynamic>? setProgress;
                                            bool isSetCompleted = false;
                                            int maxAchievedSeconds = 0;
                                            List<int> allAttempts = [];

                                            if (yogaId != null &&
                                                _progressData != null) {
                                              final yogas = List<
                                                      Map<String,
                                                          dynamic>>.from(
                                                  _progressData!['yogas']
                                                          as List? ??
                                                      []);
                                              final yogaData = yogas.firstWhere(
                                                (y) => y['yoga_id'] == yogaId,
                                                orElse: () => {},
                                              );

                                              if (yogaData.isNotEmpty) {
                                                final setsList = List<
                                                        Map<String,
                                                            dynamic>>.from(
                                                    yogaData['sets'] as List? ??
                                                        []);
                                                // Find this specific set by set_number
                                                setProgress =
                                                    setsList.firstWhere(
                                                  (s) =>
                                                      s['set_number'] == setNum,
                                                  orElse: () => {},
                                                );

                                                if (setProgress.isNotEmpty) {
                                                  isSetCompleted = setProgress[
                                                              'is_set_completed']
                                                          as bool? ??
                                                      false;
                                                  maxAchievedSeconds = setProgress[
                                                              'max_achieved_seconds']
                                                          as int? ??
                                                      0;
                                                  // Get all achieved seconds array
                                                  final allAchievedList =
                                                      setProgress[
                                                              'all_achieved_seconds']
                                                          as List?;
                                                  if (allAchievedList != null) {
                                                    allAttempts =
                                                        allAchievedList
                                                            .map(
                                                                (e) => e as int)
                                                            .toList();
                                                  }
                                                }
                                              }
                                            }

                                            return Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 14,
                                                  backgroundColor:
                                                      isSetCompleted
                                                          ? AppColors.green
                                                              .withValues(
                                                                  alpha: 0.15)
                                                          : maxAchievedSeconds >
                                                                  0
                                                              ? AppColors.orange
                                                                  .withValues(
                                                                      alpha:
                                                                          0.12)
                                                              : primaryColor
                                                                  .withValues(
                                                                      alpha:
                                                                          0.08),
                                                  child: Icon(
                                                    isSetCompleted
                                                        ? Icons.check_rounded
                                                        : maxAchievedSeconds > 0
                                                            ? Icons
                                                                .pending_outlined
                                                            : Icons
                                                                .circle_outlined,
                                                    size: 14,
                                                    color: isSetCompleted
                                                        ? AppColors.green
                                                        : maxAchievedSeconds > 0
                                                            ? AppColors.orange
                                                            : AppColors.teal800,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Text(
                                                            'Set $setNum',
                                                            style: GoogleFonts
                                                                .poppins(
                                                              fontSize: 12.5,
                                                              color: AppColors
                                                                  .deepTeal,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                          if (allAttempts
                                                              .isNotEmpty) ...[
                                                            const SizedBox(
                                                                width: 6),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                horizontal: 6,
                                                                vertical: 2,
                                                              ),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: AppColors
                                                                    .teal800
                                                                    .withValues(
                                                                        alpha:
                                                                            0.1),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            6),
                                                              ),
                                                              child: Text(
                                                                '${allAttempts.length} ${allAttempts.length == 1 ? 'attempt' : 'attempts'}',
                                                                style:
                                                                    GoogleFonts
                                                                        .poppins(
                                                                  fontSize: 9,
                                                                  color: AppColors
                                                                      .teal800,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                      if (allAttempts
                                                          .isNotEmpty) ...[
                                                        const SizedBox(
                                                            height: 6),
                                                        Row(
                                                          children: [
                                                            Icon(
                                                              Icons
                                                                  .history_rounded,
                                                              size: 12,
                                                              color: AppColors
                                                                  .teal800
                                                                  .withValues(
                                                                      alpha:
                                                                          0.6),
                                                            ),
                                                            const SizedBox(
                                                                width: 6),
                                                            if (allAttempts
                                                                    .length >
                                                                3)
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        right:
                                                                            4),
                                                                child: Text(
                                                                  '...',
                                                                  style: GoogleFonts
                                                                      .poppins(
                                                                    fontSize:
                                                                        11,
                                                                    color: AppColors
                                                                        .teal800,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                  ),
                                                                ),
                                                              ),
                                                            Expanded(
                                                              child: Wrap(
                                                                spacing: 6,
                                                                runSpacing: 4,
                                                                children: allAttempts
                                                                    .skip(allAttempts.length >
                                                                            3
                                                                        ? allAttempts.length -
                                                                            3
                                                                        : 0)
                                                                    .map(
                                                                        (attempt) {
                                                                  final isLast =
                                                                      attempt ==
                                                                          allAttempts
                                                                              .last;
                                                                  return Container(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .symmetric(
                                                                      horizontal:
                                                                          8,
                                                                      vertical:
                                                                          4,
                                                                    ),
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      gradient:
                                                                          LinearGradient(
                                                                        colors: isLast
                                                                            ? [
                                                                                AppColors.primaryColor.withValues(alpha: 0.15),
                                                                                AppColors.primaryColor.withValues(alpha: 0.1),
                                                                              ]
                                                                            : [
                                                                                AppColors.white.withValues(alpha: 0.8),
                                                                                AppColors.white.withValues(alpha: 0.6),
                                                                              ],
                                                                      ),
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              6),
                                                                      border:
                                                                          Border
                                                                              .all(
                                                                        color: isLast
                                                                            ? AppColors.primaryColor.withValues(alpha: 0.4)
                                                                            : AppColors.black.withValues(alpha: 0.12),
                                                                        width: isLast
                                                                            ? 1.5
                                                                            : 1,
                                                                      ),
                                                                      boxShadow:
                                                                          isLast
                                                                              ? [
                                                                                  BoxShadow(
                                                                                    color: AppColors.primaryColor.withValues(alpha: 0.2),
                                                                                    blurRadius: 4,
                                                                                    offset: const Offset(0, 2),
                                                                                  ),
                                                                                ]
                                                                              : null,
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        if (isLast)
                                                                          const Padding(
                                                                            padding:
                                                                                EdgeInsets.only(right: 3),
                                                                            child:
                                                                                Icon(
                                                                              Icons.play_arrow_rounded,
                                                                              size: 12,
                                                                              color: AppColors.primaryColor,
                                                                            ),
                                                                          ),
                                                                        Text(
                                                                          '$attempt',
                                                                          style:
                                                                              GoogleFonts.poppins(
                                                                            fontSize:
                                                                                11,
                                                                            color: isLast
                                                                                ? AppColors.primaryColor
                                                                                : AppColors.black60,
                                                                            fontWeight: isLast
                                                                                ? FontWeight.w700
                                                                                : FontWeight.w600,
                                                                          ),
                                                                        ),
                                                                        Text(
                                                                          's',
                                                                          style:
                                                                              GoogleFonts.poppins(
                                                                            fontSize:
                                                                                9,
                                                                            color: isLast
                                                                                ? AppColors.primaryColor.withValues(alpha: 0.8)
                                                                                : AppColors.black60.withValues(alpha: 0.7),
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  );
                                                                }).toList(),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                if (maxAchievedSeconds > 0)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: isSetCompleted
                                                          ? AppColors.green
                                                              .withValues(
                                                                  alpha: 0.12)
                                                          : AppColors.orange
                                                              .withValues(
                                                                  alpha: 0.12),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                      border: Border.all(
                                                        color: isSetCompleted
                                                            ? AppColors.green
                                                                .withValues(
                                                                    alpha: 0.3)
                                                            : AppColors.orange
                                                                .withValues(
                                                                    alpha: 0.3),
                                                        width: 1,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      isSetCompleted
                                                          ? 'Completed'
                                                          : 'Partial',
                                                      style:
                                                          GoogleFonts.poppins(
                                                        fontSize: 9.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: isSetCompleted
                                                            ? AppColors.green
                                                            : AppColors.orange,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // (Top-right badge removed ? using leading image indicator)

                              // Bottom-right: Enhanced Start button with gradient and animation
                              if (widget.enabled && !isCompleted)
                                Positioned(
                                  bottom: 12,
                                  right: 12,
                                  child: Tooltip(
                                    message: 'Start',
                                    child: Semantics(
                                      button: true,
                                      label: 'Start yoga',
                                      child: TweenAnimationBuilder<double>(
                                        duration:
                                            const Duration(milliseconds: 1500),
                                        tween: Tween(begin: 0.0, end: 1.0),
                                        curve: Curves.easeInOut,
                                        builder: (context, value, child) {
                                          return Transform.scale(
                                            scale: 1.0 +
                                                (0.05 *
                                                    (0.5 -
                                                        (value - 0.5).abs()) *
                                                    4),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    AppColors.primaryColor,
                                                    AppColors.primaryColor
                                                        .withValues(
                                                            alpha: 0.85),
                                                  ],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(30),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: AppColors
                                                        .primaryColor
                                                        .withValues(
                                                            alpha: 0.3 +
                                                                (0.2 * value)),
                                                    blurRadius:
                                                        12 + (4 * value),
                                                    offset: const Offset(0, 4),
                                                    spreadRadius: value * 2,
                                                  ),
                                                  BoxShadow(
                                                    color: AppColors.black
                                                        .withValues(alpha: 0.1),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: ElevatedButton.icon(
                                                onPressed: () {
                                                  final scheduled = _controller
                                                      .yogaNames
                                                      .map((y) =>
                                                          Map<String,
                                                                  dynamic>.from(
                                                              y as Map))
                                                      .toList();
                                                  final recordYogas = List<
                                                      Map<String,
                                                          dynamic>>.from(
                                                    _progressData?['yogas']
                                                            as List? ??
                                                        const [],
                                                  );
                                                  final tappedPose =
                                                      scheduled.cast<
                                                          Map<String,
                                                              dynamic>>().firstWhere(
                                                    (y) =>
                                                        y['yoga_id'] == yogaId,
                                                    orElse: () => {
                                                      'yoga_id': yogaId,
                                                      'yoga_name': yoga,
                                                      'sets': sets,
                                                      'seconds': seconds,
                                                    },
                                                  );
                                                  final plan =
                                                      RoutineTodayProgressHelper
                                                          .buildYogaSessionPlan(
                                                    scheduledPoses: scheduled,
                                                    recordYogas: recordYogas,
                                                    tappedPose: tappedPose,
                                                  );
                                                  if (plan.isEmpty) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'All poses for today are completed.',
                                                        ),
                                                      ),
                                                    );
                                                    return;
                                                  }
                                                  final startPose =
                                                      plan.poses[
                                                          plan.initialIndex];
                                                  final startId =
                                                      startPose['yoga_id']
                                                          as int?;
                                                  Get.to(() => YogaDetailPage(
                                                        yogaName: plan
                                                            .names[plan
                                                                .initialIndex],
                                                        allYogaNames:
                                                            plan.names,
                                                        routineId:
                                                            widget.routineId,
                                                        yogaId: startId,
                                                        yogaCodeId: startId,
                                                        categoryId: null,
                                                        sets: (startPose[
                                                                    'sets']
                                                                as int?) ??
                                                            sets,
                                                        seconds: (startPose[
                                                                    'seconds']
                                                                as int?) ??
                                                            seconds,
                                                        initialYogaIndex:
                                                            plan.initialIndex,
                                                      ));
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  elevation: 0,
                                                  backgroundColor:
                                                      AppColors.transparent,
                                                  shadowColor:
                                                      AppColors.transparent,
                                                  foregroundColor:
                                                      AppColors.white,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 16,
                                                      vertical: 10),
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              30)),
                                                ),
                                                icon: const Icon(
                                                  Icons.play_circle_filled,
                                                  color: AppColors.white,
                                                  size: 20,
                                                ),
                                                label: Text(
                                                  'Start',
                                                  style: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13,
                                                    color: AppColors.white,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                        onEnd: () {
                                          // Loop animation
                                          if (mounted) {
                                            setState(() {});
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              if (!widget.enabled)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    ignoring: true,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color: AppColors.transparent,
                                      ),
                                    ),
                                  ),
                                ),
                              if (!isAvailable)
                                Positioned.fill(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.grey200.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: AppColors.orange,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'Upgrade Plan',
                                          style: TextStyle(
                                            color: AppColors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      );
    }); // Close Obx
  }

  /// Builds an optimized shimmer loading skeleton for the yoga list
  Widget _buildYogaListShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          // Progress card shimmer
          Shimmer.fromColors(
            baseColor: AppColors.grey.withValues(alpha: 0.3),
            highlightColor: AppColors.white.withValues(alpha: 0.8),
            period: const Duration(milliseconds: 1500),
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Yoga cards shimmer
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Shimmer.fromColors(
                baseColor: AppColors.grey.withValues(alpha: 0.25),
                highlightColor: AppColors.white.withValues(alpha: 0.8),
                period: Duration(milliseconds: 1400 + (index * 100)),
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    color: AppColors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
