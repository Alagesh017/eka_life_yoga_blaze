import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/profile_flow_theme.dart';
import '../controller/body_shape_controller.dart';
import '../model/body_shape_model.dart';

class BodyShapeGridItem extends StatelessWidget {
  final BodyShape shape;
  final VoidCallback onTap;

  const BodyShapeGridItem({
    required this.shape,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BodyShapeController>(); 

    return Obx(() {
      final bool isSelected = shape.name == controller.selectedShape.value;

      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 150),
          scale: isSelected ? 0.98 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: isSelected
                  ? ProfileFlowTheme.accentSurface(context)
                  : ProfileFlowTheme.cardSurface(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected
                    ? AppColors.teal400
                    : ProfileFlowTheme.border(context),
                width: isSelected ? 2.5 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: ProfileFlowTheme.cardShadow(context),
                  blurRadius: isSelected ? 12 : 8,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Container(
              margin: const EdgeInsets.all(4), // inner ring effect
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.teal400
                      : ProfileFlowTheme.border(context),
                  width: 1.1,
                ),
              ),
              child: Stack(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              shape.image,
                              fit: BoxFit.contain,
                              width: double.infinity,
                              alignment: Alignment.center,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.broken_image_outlined,
                                color: ProfileFlowTheme.mutedText(context),
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                        child: Text(
                          shape.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: ProfileFlowTheme.bodyText(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.teal700,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.teal700.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.check, size: 14, color: AppColors.white),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
