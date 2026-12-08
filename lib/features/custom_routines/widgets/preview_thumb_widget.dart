import 'package:flutter/material.dart';
import '../../../styles/themes/app_colors.dart';
import '../helpers/custom_routine_theme.dart';

class PreviewThumb extends StatelessWidget {
  const PreviewThumb({super.key, required this.imageUrl});
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(10);
    const double w = 48, h = 48;

    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: border,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.image,
          color: CustomRoutineTheme.primaryTeal(context),
          size: 18,
        ),
      );
    }

    return ClipRRect(
      borderRadius: border,
      child: Image.network(
        imageUrl!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            color: AppColors.grey100,
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: CustomRoutineTheme.primaryTeal(context),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stack) {
          return Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: border,
            ),
            child: const Icon(Icons.broken_image_outlined,
                color: AppColors.grey, size: 18),
          );
        },
      ),
    );
  }
}
