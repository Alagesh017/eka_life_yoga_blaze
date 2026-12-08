import 'package:flutter/material.dart';

import '../../yoga_blaze/view/yoga_blaze_practice_screen.dart';

/// Legacy entry — same Blaze camera as sample `lib/pose/pose_camera_view.dart`.
class YogaPracticeScreen extends StatelessWidget {
  const YogaPracticeScreen({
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

  @override
  Widget build(BuildContext context) {
    final codeId = yogaCodeId ?? yogaId;
    if (codeId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text('Missing yoga code id')),
      );
    }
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
    );
  }
}