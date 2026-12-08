import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../yoga_blaze/view/yoga_blaze_practice_screen.dart';
import '../../yoga_calculation/calculation.dart';
import '../../yoga_calculation/calculation_controller.dart';
import '../../yoga_calculation/calculation_service.dart';
import '../../yoga_sequence/yoga_sequence_config.dart';
import '../../yoga_sequence/yoga_sequence_runtime.dart';
import '../widgets/yoga_ai_loading_screen.dart';

/// Parameters needed to open the yoga camera after dart logic is prefetched.
class YogaExerciseLaunchArgs {
  const YogaExerciseLaunchArgs({
    required this.title,
    required this.imgPath,
    required this.metValue,
    required this.allYogaNames,
    this.routineId,
    this.yogaId,
    this.yogaCodeId,
    this.categoryId,
    this.sets,
    this.seconds,
    this.initialYogaIndex = 0,
    this.sequenceConfig = const YogaSequenceConfig(isSequence: false),
  });

  final String title;
  final String imgPath;
  final double metValue;
  final List<String> allYogaNames;
  final int? routineId;
  final int? yogaId;
  final int? yogaCodeId;
  final int? categoryId;
  final int? sets;
  final int? seconds;
  final int initialYogaIndex;
  final YogaSequenceConfig sequenceConfig;

  int? resolveYogaCodeId() => yogaCodeId ?? yogaId;
}

/// Shows loading UI, calls [convert_code_yoga], then opens [YogaBlazePracticeScreen].
/// Uses the same [Navigator] as [context] to avoid Hero / route stack conflicts.
/// Pushes the pre-camera loader → [YogaBlazePracticeScreen].
Future<Object?> launchYogaCamera(
  YogaExerciseLaunchArgs args,
  BuildContext context,
) {
  if (Get.isSnackbarOpen) {
    Get.closeAllSnackbars();
  }
  Calculation.resetState();
  YogaSequenceRuntime.configure(args.sequenceConfig);
  YogaSequenceRuntime.setCoverImagePathForActivity(args.imgPath);
  // Routine flow stays on the home nested navigator so back can pop to today's list.
  final useRootNavigator = args.routineId == null;
  return Navigator.of(context, rootNavigator: useRootNavigator).push<Object?>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => YogaPreCameraLoader(args: args),
      transitionsBuilder: (_, __, ___, child) => child,
    ),
  );
}

class YogaPreCameraLoader extends StatefulWidget {
  const YogaPreCameraLoader({super.key, required this.args});

  final YogaExerciseLaunchArgs args;

  @override
  State<YogaPreCameraLoader> createState() => _YogaPreCameraLoaderState();
}

class _YogaPreCameraLoaderState extends State<YogaPreCameraLoader> {
  bool _cancelled = false;
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetchAndOpen());
  }

  Future<void> _prefetchAndOpen() async {
    if (!mounted || _cancelled) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final yogaCodeId = widget.args.resolveYogaCodeId();
      if (yogaCodeId == null) {
        _fail('Could not start yoga — missing yoga ID.');
        return;
      }

      if (!Get.isRegistered<CalculationController>()) {
        _fail('Yoga services are still starting. Please try again in a moment.');
        return;
      }
      if (!Get.isRegistered<CalculationService>()) {
        _fail('Yoga services are still starting. Please try again in a moment.');
        return;
      }
      final calcCtrl = Get.find<CalculationController>();
      final calcSvc = Get.find<CalculationService>();
      final result = await calcCtrl.getYogaLogicCode(
        yogaCodeId: yogaCodeId,
        forceRefresh: true,
      );

      if (!mounted || _cancelled) return;

      if (kDebugMode) {
        final code = result?['dartLogicCode'];
        debugPrint(
          '[YogaCodeFetch] UI yogaCodeId=$yogaCodeId '
          'fetched=${code != null && code.isNotEmpty} '
          'apiUrl=${result?['apiFetchUrl'] ?? calcSvc.lastFetchApiUrl ?? "n/a"} '
          'blobSource=${result?['blobSource'] ?? calcSvc.lastBlobSourceUrl ?? "n/a"}',
        );
      }

      final code = result?['dartLogicCode'];
      if (code == null || code.isEmpty) {
        final msg = calcCtrl.errorMessage.value.isNotEmpty
            ? calcCtrl.errorMessage.value
            : 'Failed to load AI yoga logic. Check your connection and try again.';
        _fail(msg);
        return;
      }

      try {
        await Calculation.preloadLogicAsync(
          dartLogicCode: code,
          expectedHash: result?['expectedHash'] ?? '',
        );
      } catch (e) {
        _fail('Yoga logic could not be prepared: $e');
        return;
      }

      if (!mounted || _cancelled) return;

      final sessionKey =
          '${widget.args.yogaCodeId ?? widget.args.yogaId ?? 0}-${DateTime.now().millisecondsSinceEpoch}';

      final codeId = widget.args.yogaCodeId ?? widget.args.yogaId;
      if (codeId == null) {
        _fail('Could not start yoga — missing yoga code id.');
        return;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => YogaBlazePracticeScreen.fromLaunchArgs(
            widget.args,
            yogaCodeId: codeId,
            key: ValueKey(sessionKey),
          ),
        ),
      );
    } catch (e) {
      _fail('Something went wrong while starting yoga: $e');
    }
  }

  void _fail(String message) {
    if (!mounted || _cancelled) return;
    setState(() {
      _loading = false;
      _errorMessage = message;
    });
  }

  void _exit() {
    _cancelled = true;
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return YogaAiLoadingScreen(
      yogaTitle: widget.args.title,
      title: 'Could not load yoga',
      subtitle: _errorMessage,
      isLoading: _loading,
      onBack: _exit,
      onRetry: _errorMessage != null ? () => _prefetchAndOpen() : null,
    );
  }
}
