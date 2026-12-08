import 'package:flutter/material.dart';

import '../../yoga_blaze/view/yoga_blaze_practice_screen.dart';
import '../yoga_sequence/yoga_sequence_config.dart';

/// Deprecated: heavy CameraView removed. Use [YogaBlazePracticeScreen] via [launchYogaCamera].
@Deprecated('Use YogaBlazePracticeScreen via launchYogaCamera')
class Exercise extends StatelessWidget {
  const Exercise({
    super.key,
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

  @override
  Widget build(BuildContext context) {
    final codeId = yogaCodeId ?? yogaId ?? 0;
    return YogaBlazePracticeScreen(
      title: title,
      yogaCodeId: codeId,
      imgPath: imgPath,
      metValue: metValue,
      allYogaNames: allYogaNames,
      routineId: routineId,
      yogaId: yogaId,
      categoryId: categoryId,
      sets: sets,
      seconds: seconds,
      initialYogaIndex: initialYogaIndex,
      sequenceConfig: sequenceConfig,
    );
  }
}