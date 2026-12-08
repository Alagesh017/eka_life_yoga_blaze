import 'package:flutter/material.dart';

import '../../../app/core/config/env_config.dart';
import '../../../app/core/config/globals.dart';
import '../../../widgets/eka_widgets.dart';
import '../../yoga/bindings/yoga_bindings.dart';
import '../widgets/routine/routine_select_modal.dart';
import 'helpers/home_screen_theme.dart';
import 'helpers/home_screen_utils.dart';

/// Full-screen routine picker (same APIs/logic as [RoutineSelectModal] sheet).
class RoutineSelectionPage extends StatefulWidget {
  const RoutineSelectionPage({
    super.key,
    this.allowWhenSelected = true,
  });

  final bool allowWhenSelected;

  static Future<bool?> open(
    BuildContext context, {
    bool allowWhenSelected = true,
  }) {
    YogaBindings.registerServices();
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RoutineSelectionPage(
          allowWhenSelected: allowWhenSelected,
        ),
      ),
    );
  }

  @override
  State<RoutineSelectionPage> createState() => _RoutineSelectionPageState();
}

class _RoutineSelectionPageState extends State<RoutineSelectionPage> {
  Future<void> Function()? _reloadRoutines;
  VoidCallback? _openEditDays;

  @override
  Widget build(BuildContext context) {
    final userId = Globals.sharedPreferences.getString('user_id');
    final routinesBase = '${EnvConfig.baseUrl}/yoga-routines/basic';
    final endpoint = HomeScreenUtils.buildRoutinesUri(
      routinesEndpoint: routinesBase,
      userId: userId,
      includeYoga: true,
    ).toString();

    return Scaffold(
      backgroundColor: HomeScreenTheme.routinePickerBackground(context),
      extendBodyBehindAppBar: true,
      appBar: EkaAppBar(
        title: 'Choose Routine',
        showBackButton: true,
        centerTitle: true,
        showLogo: false,
        actions: [
          IconButton(
            tooltip: 'Edit workout days',
            onPressed: () => _openEditDays?.call(),
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _reloadRoutines?.call(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + kToolbarHeight + 12,
              left: 8,
              right: 8,
            ),
            child: RoutineSelectModal(
              fullPage: true,
              bindReload: (fn) => _reloadRoutines = fn,
              bindOpenEditDays: (fn) => _openEditDays = fn,
              routinesEndpoint: endpoint,
              yogaDetailsEndpoint: '${EnvConfig.baseUrl}/yoga_main',
              onSelected: (_) {},
              allowWhenSelected: widget.allowWhenSelected,
            ),
      ),
    );
  }
}