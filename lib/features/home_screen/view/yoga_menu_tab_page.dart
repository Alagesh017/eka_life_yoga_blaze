import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../app/core/shell/home_shell_controller.dart';
import '../../../widgets/custom_appbar.dart';
import '../widgets/dashboard/yoga_section_states.dart';
import 'helpers/home_screen_theme.dart';
import 'helpers/home_routine_select_opener.dart';
import 'helpers/home_start_today_yoga_opener.dart';
import 'today_routine_detail_page.dart';

/// Shell tab: today's routine yoga list with bottom nav visible.
class YogaMenuTabPage extends StatefulWidget {
  const YogaMenuTabPage({super.key});

  @override
  State<YogaMenuTabPage> createState() => _YogaMenuTabPageState();
}

class _YogaMenuTabPageState extends State<YogaMenuTabPage> {
  TodayYogaTabSnapshot? _snapshot;
  bool _loading = true;
  Worker? _yogaTabReloadWorker;

  @override
  void initState() {
    super.initState();
    _reload();
    if (Get.isRegistered<HomeShellController>()) {
      final shell = Get.find<HomeShellController>();
      _yogaTabReloadWorker = ever(shell.yogaTabReloadToken, (_) {
        if (mounted) _reload();
      });
    }
  }

  @override
  void dispose() {
    _yogaTabReloadWorker?.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    final snap = await HomeStartTodayYogaOpener.resolveForShellTab();
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: HomeScreenTheme.contentCanvas(context),
        appBar: const CustomAppBar(
          imagePath: 'assets/app_logo.png',
          showMenu: true,
          showHomeButton: false,
        ),
        body: const FeatureSafeBody(
          child: Center(child: YogaSectionLoadingState()),
        ),
      );
    }

    final snap = _snapshot;
    if (snap == null || snap.kind == TodayYogaTabKind.noRoutine) {
      return _YogaTabPlaceholderScaffold(
        child: Column(
          children: [
            const YogaSectionEmptyState(hasRoutine: false),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                await showHomeRoutineSelectModal(
                  context,
                  allowWhenSelected: true,
                );
                await _reload();
              },
              child: const Text('Select routine'),
            ),
          ],
        ),
      );
    }

    final ready = snap;
    final noWeekdaySession = ready.kind == TodayYogaTabKind.restDay;
    return TodayRoutineDetailPage(
      key: ValueKey(
        'shell-yoga-${ready.routineId}-${noWeekdaySession ? 'rest' : ready.dayKey}',
      ),
      routineId: ready.routineId!,
      routineName: ready.routineName ?? 'Routine',
      dayKey: noWeekdaySession ? '' : ready.dayKey!,
      userId: ready.userId,
      routineMetadata: ready.routineMetadata,
      embeddedInShell: true,
      noWeekdaySession: noWeekdaySession,
    );
  }
}

class _YogaTabPlaceholderScaffold extends StatelessWidget {
  const _YogaTabPlaceholderScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeScreenTheme.contentCanvas(context),
      appBar: const CustomAppBar(
        imagePath: 'assets/app_logo.png',
        showMenu: true,
        showHomeButton: false,
      ),
      body: FeatureSafeBody(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: FeatureShellScrollPadding.list(context),
          child: child,
        ),
      ),
    );
  }
}