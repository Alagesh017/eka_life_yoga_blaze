import 'package:flutter/material.dart';

import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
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

  @override
  void initState() {
    super.initState();
    _reload();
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

    if (snap.kind == TodayYogaTabKind.restDay) {
      return const _YogaTabPlaceholderScaffold(
        child: YogaSectionRestDayState(),
      );
    }

    final ready = snap;
    return TodayRoutineDetailPage(
      key: ValueKey('shell-yoga-${ready.routineId}-${ready.dayKey}'),
      routineId: ready.routineId!,
      routineName: ready.routineName ?? 'Routine',
      dayKey: ready.dayKey!,
      userId: ready.userId,
      routineMetadata: ready.routineMetadata,
      embeddedInShell: true,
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