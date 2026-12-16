// ignore_for_file: deprecated_member_use, library_private_types_in_public_api
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../widgets/common_widgets/exit_confirmation_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../app/common/widgets_lib/shared_widgets/glass_bottom_nav_bar.dart';
import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/shell/home_shell_controller.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../styles/themes/app_button_theme.dart';
import '../../../styles/themes/app_colors.dart';
import 'helpers/activity_page_theme.dart';
import 'helpers/yoga_activity_refresh.dart';
import 'helpers/yoga_activity_user_id.dart';
import '../../../utils/performance_logger.dart';
import '../../../app/core/navigation/app_drawer_opener.dart';
import '../../../widgets/custom_appbar.dart';
import '../../../widgets/drawer/view/drawer_view.dart';
import 'controller/yoga_activity_controller.dart';
import 'service/yoga_activity_service.dart';
import 'widgets/activity_card_compact.dart';
import 'widgets/activity_card_timeline.dart';
import 'widgets/calender_sheet.dart';
import 'widgets/date_picker_field.dart';
import 'widgets/summary_tiles.dart';
import 'widgets/time_filter_row.dart';


class YogaActivityPage extends StatelessWidget {
  final String? subjectUserId;
  final String? subjectDisplayName;
  final bool staffView;

  /// When opened via [Navigator.push] (e.g. yoga today's session), show back and pop normally.
  final bool allowNavigatorPop;

  const YogaActivityPage({
    super.key,
    this.subjectUserId,
    this.subjectDisplayName,
    this.staffView = false,
    this.allowNavigatorPop = false,
  });

  String get _controllerTag => 'yoga_activity_${subjectUserId ?? 'self'}';

  _YogaActivityPageViewController get vc =>
      Get.find<_YogaActivityPageViewController>(tag: _controllerTag);

  List<dynamic> _eventLoader(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    final set = vc.c?.highlightDates ?? {};
    return set.contains(key) ? ['hasData'] : [];
  }

  Future<void> _openCalendarSheet(BuildContext context) async {
    if (vc.c == null) return;
    await showAppModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ActivityPageTheme.cardSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return BottomSheetSafeBody(
          child: CalendarSheet(
          firstDay: vc.firstDay,
          lastDay: vc.lastDay,
          focusedDay: vc.selectedDay ?? vc.focusedDay,
          selectedDay: vc.selectedDay,
          highlightDates: vc.c!.highlightDates,
          eventLoader: _eventLoader,
          onSelect: (selected, focused) async {
            final key = DateTime(selected.year, selected.month, selected.day);
            vc.applyCalendarSelection(key, focused);
            if (context.mounted) {
              Navigator.of(context).pop();
            }
            vc.c?.selectDate(key, tz: TimezoneUtils.deviceTz());
          },
        ),
        );
      },
    );
  }

  Future<void> _scrollToTop() async {
    if (!vc.scrollController.hasClients) return;
    await vc.scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  /// Opens the share bottom sheet, pre-filled with today's stats and
  /// the top 5 poses by accuracy.
  

  /// Takes the day's activities and returns them sorted by accuracy descending, top 7.
  

  @override
  Widget build(BuildContext context) {
    final primaryColor = ActivityPageTheme.detailPrimary(context);
    return GetBuilder<_YogaActivityPageViewController>(
      tag: _controllerTag,
      init: _YogaActivityPageViewController(
        subjectUserId: subjectUserId,
        subjectDisplayName: subjectDisplayName,
        staffView: staffView,
      ),
      builder: (viewCtrl) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          viewCtrl.ensureBootstrap(context);
        });

        final useNavigatorBack = staffView || allowNavigatorPop;

        return PopScope(
        canPop: useNavigatorBack,
        onPopInvoked: useNavigatorBack
            ? null
            : (didPop) async {
                if (didPop) return;
                if (Get.isRegistered<HomeShellController>()) {
                  await Get.find<HomeShellController>()
                      .handleShellSystemBack(context);
                  return;
                }
                final shouldExit = await showExitConfirmationDialog(context);
                if (shouldExit == true) {
                  SystemNavigator.pop();
                }
              },
        child: Scaffold(
          backgroundColor: ActivityPageTheme.pageBackground(context),
          endDrawer: staffView ? null : CustomDrawer(),
          appBar: CustomAppBar(
            imagePath: staffView ? null : 'assets/app_logo.png',
            title: staffView ? (subjectDisplayName ?? 'Member activity') : null,
            showHomeButton: false,
            showMenu: !staffView,
            showBackButton: useNavigatorBack,
            showBrandTitle: !staffView,
            showCrown: !staffView,
            onBackPressed:
                useNavigatorBack ? () => Navigator.of(context).pop() : null,
            onMenuPressed: staffView
                ? null
                : () => AppDrawerOpener.open(context),
          ),
          body: viewCtrl.booting || viewCtrl.c == null
              ? _buildBootingShimmer(context)
              : Stack(
                  children: [
                    Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.all(12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: ActivityPageTheme.headerPanelGradient(
                                context,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: ActivityPageTheme.isDark(context)
                                ? Border.all(
                                    color: ActivityPageTheme.border(context),
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: ActivityPageTheme.cardShadow(context),
                                blurRadius: viewCtrl.showTopShadow ? 14 : 10,
                                offset: Offset(0, viewCtrl.showTopShadow ? 6 : 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: DatePickerField(
                                      display: DateFormat("MMMM dd, yyyy")
                                          .format(DateTime.parse(
                                              viewCtrl.c!.selectedDate)),
                                      onTap: () => _openCalendarSheet(context),
                                      primaryColor: primaryColor,
                                      loading: viewCtrl.c!.loadingCalendar,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: 46,
                                    child: OutlinedButton.icon(
                                      onPressed: viewCtrl.toggleCardMode,
                                      icon: Icon(
                                        viewCtrl.useTimelineCards
                                            ? Icons.view_agenda_rounded
                                            : Icons.timeline_rounded,
                                      ),
                                      label: Text(viewCtrl.useTimelineCards
                                          ? 'Compact'
                                          : 'Timeline'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: SummaryTile(
                                      icon: Icons.local_fire_department_outlined,
                                      label: "Calories",
                                      subtitle: "Today",
                                      value: '${viewCtrl.c!.totalKcal} kcal',
                                      color: AppColors.redAccent,
                                      trendDelta: viewCtrl.c!.trendKcalPct,
                                      fillGradient: LinearGradient(
                                        colors: [
                                          ActivityPageTheme.statCardSurface(
                                              context),
                                          ActivityPageTheme.elevatedSurface(
                                              context),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SummaryTile(
                                      icon: Icons.event_available_outlined,
                                      label: "Sessions",
                                      subtitle: "Completed",
                                      value: '${viewCtrl.c!.sessions}',
                                      color: AppColors.indigo,
                                      trendDelta: viewCtrl.c!.trendSessionsPct,
                                      fillGradient: LinearGradient(
                                        colors: [
                                          ActivityPageTheme.elevatedSurface(
                                              context),
                                          ActivityPageTheme.statCardSurface(
                                              context),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SummaryTile(
                                      icon: Icons.hourglass_bottom_outlined,
                                      label: "Time",
                                      subtitle: "Hold",
                                      value:
                                          _formatSeconds(viewCtrl.c!.totalHoldSeconds),
                                      color: AppColors.teal700,
                                      trendDelta: viewCtrl.c!.trendHoldPct,
                                      fillGradient: LinearGradient(
                                        colors: [
                                          ActivityPageTheme.elevatedSurface(
                                              context),
                                          ActivityPageTheme.statCardSurface(
                                              context),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TimeFilterRow(
                                startTime: viewCtrl.c!.startTime,
                                endTime: viewCtrl.c!.endTime,
                                onPickedStart: (t) async => viewCtrl.c!
                                    .setStart(t, tz: TimezoneUtils.deviceTz()),
                                onPickedEnd: (t) async => viewCtrl.c!
                                    .setEnd(t, tz: TimezoneUtils.deviceTz()),
                                onClear: () => viewCtrl.c!
                                    .clearTimeFilter(tz: TimezoneUtils.deviceTz()),
                                primaryColor: primaryColor,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: viewCtrl.c!.loading
                              ? _buildActivitiesShimmer(
                                  context, viewCtrl.useTimelineCards)
                              : viewCtrl.c!.activities.isEmpty
                                  ? _EnhancedEmptyState(
                                      onChooseDate: () =>
                                          _openCalendarSheet(context),
                                      onClearFilter: (viewCtrl.c!.startTime != null ||
                                              viewCtrl.c!.endTime != null)
                                          ? () => viewCtrl.c!.clearTimeFilter(
                                              tz: TimezoneUtils.deviceTz())
                                          : null,
                                    )
                                  : RefreshIndicator(
                                      onRefresh: () => viewCtrl.c!
                                          .fetchDay(tz: TimezoneUtils.deviceTz()),
                                      child: viewCtrl.useTimelineCards
                                          ? _buildTimelineView(context)
                                          : _buildCompactView(context),
                                    ),
                        ),
                      ],
                    ),

                    // Scroll-to-top FAB, bottom-right
                    Positioned(
                      right: 16,
                      bottom: staffView
                          ? 16
                          : GlassBottomNavBar.reservedHeight(context) + 8,
                      child: AnimatedScale(
                        scale: viewCtrl.showToTopFab ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        child: viewCtrl.showToTopFab
                            ? FloatingActionButton.extended(
                                heroTag: 'scroll_top_fab',
                                onPressed: _scrollToTop,
                                icon: const Icon(Icons.arrow_upward_rounded),
                                label: const Text('Top'),
                                backgroundColor: primaryColor,
                                foregroundColor: AppColors.white,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),

                    // Share FAB, bottom-left (hidden)
                    // Positioned(
                    //   left: 16,
                    //   bottom: 16,
                    //   child: FloatingActionButton.extended(
                    //     heroTag: 'share_fab',
                    //     onPressed: () => _openShareSheet(context),
                    //     icon: const Icon(Icons.ios_share_rounded),
                    //     label: const Text('Share'),
                    //     backgroundColor: primaryColor,
                    //     foregroundColor: AppColors.white,
                    //   ),
                    // ),
                  ],
                ),
        ),
      );
      },
    );
  }

  String _formatSeconds(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${sec}s';
    return '${sec}s';
  }

  /// Builds timeline view with date headers
  Widget _buildTimelineView(BuildContext context) {
    final groupedActivities = <String, List<Map<String, dynamic>>>{};

    // Group activities by date
    for (final activity in vc.c!.activities) {
      final timestamp = TimezoneUtils.parseActivityTimestamp(
            Map<String, dynamic>.from(activity),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final dateKey = DateFormat('yyyy-MM-dd').format(timestamp);

      if (!groupedActivities.containsKey(dateKey)) {
        groupedActivities[dateKey] = [];
      }
      groupedActivities[dateKey]!.add(activity);
    }

    final dates = groupedActivities.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    final bottomPad = staffView
        ? 16.0
        : FeatureShellScrollPadding.list(context).bottom;
    return ListView.builder(
      controller: vc.scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
      itemCount: dates.fold<int>(
          0, (sum, date) => sum + groupedActivities[date]!.length + 1),
      itemBuilder: (context, index) {
        int currentIndex = index;

        for (final date in dates) {
          final activities = groupedActivities[date]!;

          // Date header
          if (currentIndex == 0) {
            final dateTime = DateTime.parse(date);
            return Padding(
              padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
              child: Text(
                DateFormat('EEEE, MMMM d, yyyy').format(dateTime),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ActivityPageTheme.mutedText(context),
                ),
              ),
            );
          }

          currentIndex--;

          // Activity cards
          if (currentIndex < activities.length) {
            final activity = activities[currentIndex];
            final activityIndex = dates.indexOf(date) * 10 + currentIndex;

            return TweenAnimationBuilder<double>(
              key: ValueKey('activity-${activity['id']}-$activityIndex'),
              duration: Duration(milliseconds: 320 + (activityIndex * 40)),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, animValue, _) {
                return Transform.translate(
                  offset: Offset(0, 10 * (1 - animValue)),
                  child: Opacity(
                    opacity: animValue,
                    child: ActivityCardTimeline(
                      activity: activity,
                      hideDate: true,
                    ),
                  ),
                );
              },
            );
          }

          currentIndex -= activities.length;
        }

        return const SizedBox.shrink();
      },
    );
  }

  /// Builds compact view without date headers
  Widget _buildCompactView(BuildContext context) {
    final bottomPad = staffView
        ? 16.0
        : FeatureShellScrollPadding.list(context).bottom;
    return ListView.builder(
      controller: vc.scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
      itemCount: vc.c!.activities.length,
      itemBuilder: (context, index) {
        final activity = vc.c!.activities[index];

        return TweenAnimationBuilder<double>(
          key: ValueKey('activity-${activity['id']}-$index'),
          duration: Duration(milliseconds: 320 + (index * 40)),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, animValue, _) {
            return Transform.translate(
              offset: Offset(0, 10 * (1 - animValue)),
              child: Opacity(
                opacity: animValue,
                child: ActivityCardCompact(activity: activity),
              ),
            );
          },
        );
      },
    );
  }

  /// Builds shimmer skeleton for initial page loading
  Widget _buildBootingShimmer(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Header shimmer
          Shimmer.fromColors(
            baseColor: ActivityPageTheme.shimmerBase(context),
            highlightColor: ActivityPageTheme.shimmerHighlight(context),
            period: const Duration(milliseconds: 1400),
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                color: ActivityPageTheme.cardSurface(context),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Activity cards shimmer
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
              itemCount: 5,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                return Shimmer.fromColors(
                  baseColor: ActivityPageTheme.shimmerBase(context),
                  highlightColor: ActivityPageTheme.shimmerHighlight(context),
                  period: Duration(milliseconds: 1400 + (index * 100)),
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: ActivityPageTheme.cardSurface(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Builds shimmer skeleton for activities loading
  Widget _buildActivitiesShimmer(BuildContext context, bool isTimeline) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        return Shimmer.fromColors(
          baseColor: ActivityPageTheme.shimmerBase(context),
          highlightColor: ActivityPageTheme.shimmerHighlight(context),
          period: Duration(milliseconds: 1300 + (index * 80)),
          child: Container(
            height: isTimeline ? 140 : 100,
            decoration: BoxDecoration(
              color: ActivityPageTheme.cardSurface(context),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }
}

class _YogaActivityPageViewController extends GetxController {
  _YogaActivityPageViewController({
    this.subjectUserId,
    this.subjectDisplayName,
    this.staffView = false,
  });

  final String? subjectUserId;
  final String? subjectDisplayName;
  final bool staffView;

  YogaActivityController? c;
  bool booting = true;

  late DateTime focusedDay;
  DateTime? selectedDay;
  late final DateTime firstDay;
  late final DateTime lastDay;

  final ScrollController scrollController = ScrollController();
  bool showTopShadow = false;
  bool showToTopFab = false;
  bool useTimelineCards = true;
  bool _bootstrapped = false;
  Worker? _activityRefreshWorker;

  @override
  void onInit() {
    super.onInit();
    final now = DateTime.now();
    final todayKey = DateTime(now.year, now.month, now.day);
    firstDay = DateTime.now().subtract(const Duration(days: 365 * 5));
    lastDay = DateTime.now().add(const Duration(days: 365 * 5));
    selectedDay = todayKey;
    focusedDay = todayKey;
    scrollController.addListener(_onScroll);
    _activityRefreshWorker = ever(YogaActivityRefresh.generation, (_) {
      unawaited(reloadVisibleDay());
    });
  }

  Future<void> reloadVisibleDay() async {
    final controller = c;
    if (controller == null) return;
    await Future.wait([
      controller.fetchDay(),
      controller.fetchHighlightDates(start: firstDay, end: lastDay),
    ]);
    if (!isClosed) update();
  }

  void ensureBootstrap(BuildContext context) {
    if (_bootstrapped) return;
    _bootstrapped = true;
    bootstrap(context, selectedDay!);
  }

  Future<void> bootstrap(BuildContext context, DateTime todayKey) async {
    PerformanceLogger.start('Activity Page Bootstrap');
    try {
      PerformanceLogger.start('Get User ID');
      final userId = subjectUserId ?? resolveYogaActivityUserId();
      if (userId.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User ID not found.')),
          );
        }
        booting = false;
        if (!isClosed) update();
        return;
      }
      PerformanceLogger.end('Get User ID');

      PerformanceLogger.start('Initialize Controller');
      final api = Get.find<APIClient>();
      YogaActivityStaffApi staffApi = YogaActivityStaffApi.none;
      if (staffView) {
        final isTrainer =
            Globals.sharedPreferences.getBool('isTrainerLoggedIn') ?? false;
        staffApi = isTrainer
            ? YogaActivityStaffApi.trainerToken
            : YogaActivityStaffApi.memberAppStaff;
      }
      final service = YogaActivityService(api, staffApi: staffApi);
      final controller = YogaActivityController(
        userId: userId,
        service: service,
        initialDay: todayKey,
      );
      controller.addListener(() {
        if (!isClosed) update();
      });
      c = controller;
      PerformanceLogger.end('Initialize Controller');
      if (!isClosed) update();

      await PerformanceLogger.measure(
          'Load Activity Data',
          () => c!.initLoad(
              firstDay: firstDay,
              lastDay: lastDay,
              tz: TimezoneUtils.deviceTz()));
    } finally {
      booting = false;
      if (!isClosed) update();
      PerformanceLogger.end('Activity Page Bootstrap');
    }
  }

  void applyCalendarSelection(DateTime selected, DateTime focused) {
    selectedDay = selected;
    focusedDay = focused;
    update();
  }

  void toggleCardMode() {
    useTimelineCards = !useTimelineCards;
    update();
  }

  void _onScroll() {
    final shadow = scrollController.hasClients && scrollController.offset > 2;
    final showFab = scrollController.hasClients && scrollController.offset > 240;
    if (shadow != showTopShadow || showFab != showToTopFab) {
      showTopShadow = shadow;
      showToTopFab = showFab;
      update();
    }
  }

  @override
  void onClose() {
    _activityRefreshWorker?.dispose();
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    c?.removeListener(update);
    c?.dispose();
    super.onClose();
  }
}

class _EnhancedEmptyState extends StatelessWidget {
  final VoidCallback onChooseDate;
  final VoidCallback? onClearFilter;

  const _EnhancedEmptyState({
    required this.onChooseDate,
    this.onClearFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.self_improvement,
              size: 80,
              color: ActivityPageTheme.subtleText(context),
            ),
            const SizedBox(height: 16),
            Text(
              "No Activities Found",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: ActivityPageTheme.bodyText(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "Pick a different date or clear the time filter.",
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: ActivityPageTheme.mutedText(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: onChooseDate,
                  style: AppButtonTheme.sheetPrimaryStyle(
                    Theme.of(context).brightness,
                  ),
                  icon: const Icon(Icons.calendar_today, size: 20),
                  label: const Text('Choose Date'),
                ),
                if (onClearFilter != null)
                  OutlinedButton.icon(
                    onPressed: onClearFilter,
                    style: AppButtonTheme.sheetCancelStyle(
                      Theme.of(context).brightness,
                    ),
                    icon: const Icon(Icons.clear_rounded, size: 20),
                    label: const Text('Clear filter'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}