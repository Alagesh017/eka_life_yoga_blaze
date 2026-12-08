import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/model/yoga_routine.dart';
import '../helpers/custom_routine_theme.dart';

class RoutineCard extends StatelessWidget {
  final YogaRoutine routine;
  const RoutineCard({super.key, required this.routine});

  static const String baseUrl =
      "https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/";

  @override
  Widget build(BuildContext context) {
    final relativeImage = routine.imagePath ?? '';
    final imageUrl = relativeImage.isNotEmpty
        ? '$baseUrl$relativeImage'
        : 'https://via.placeholder.com/300';

    final name = routine.name;
    final description = routine.description ?? '';

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      tween: Tween(begin: 0, end: 1),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 20),
          child: child,
        ),
      ),
      child: Card(
          elevation: 4,
          color: CustomRoutineTheme.cardSurface(context),
          shadowColor: CustomRoutineTheme.cardShadow(context),
          margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(15)),
                child: Image.network(
                  imageUrl, // non-null String
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return SizedBox(
                      height: 300,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: CustomRoutineTheme.primaryTeal(context),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => const SizedBox(
                    height: 300,
                    child: Center(
                      child: Icon(
                        Icons.broken_image,
                        size: 100,
                        color: AppColors.grey,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name, // non-null String
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: CustomRoutineTheme.headingText(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description, // non-null String
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: CustomRoutineTheme.mutedText(context),
                      ),
                      textAlign: TextAlign.justify,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                  ],
                ),
              ),
            ],
          ),
      ),
    );
  }
}
