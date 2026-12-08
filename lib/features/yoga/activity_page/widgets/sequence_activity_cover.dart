import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../helpers/sequence_activity_helpers.dart';

class SequenceActivityCover extends StatelessWidget {
  const SequenceActivityCover({
    super.key,
    required this.activity,
    this.size = 56,
  });

  final Map<String, dynamic> activity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = SequenceActivityHelpers.coverImageUrl(activity);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        color: AppColors.grey200,
        child: url != null
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _Placeholder(),
              )
            : _Placeholder(),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.self_improvement_rounded,
        color: AppColors.grey400,
        size: 28,
      ),
    );
  }
}
