import 'package:flutter/material.dart';
import '../../../../styles/themes/app_colors.dart';

class ReviewButtonWidget extends StatelessWidget {
  final VoidCallback onPressed;

  const ReviewButtonWidget({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 80,
      left: 16,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryColor.withValues(alpha: 0.9),
              AppColors.darkTeal.withValues(alpha: 0.95),
            ],
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.2),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: onPressed,
            child: const Center(
              child: Icon(
                Icons.rate_review_rounded,
                color: AppColors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
