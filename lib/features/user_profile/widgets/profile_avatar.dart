import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.imageAsset,
    this.radius = 48,
  });

  final String imageAsset;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryColor.withValues(alpha: 0.35),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: HomeScreenTheme.cardSurface(context),
        child: ClipOval(
          child: Image.asset(
            imageAsset,
            width: radius * 2,
            height: radius * 2,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(
              Icons.person_rounded,
              size: radius * 1.4,
              color: AppColors.primaryColor,
            ),
          ),
        ),
      ),
    );
  }
}