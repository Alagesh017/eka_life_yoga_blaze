import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../helpers/custom_routine_theme.dart';

/// Tutorial overlay widget for yoga category selection page
class TutorialOverlayWidget extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final GlobalKey targetKey;
  final String title;
  final String description;
  final String shape; // 'circle' or 'rectangle'
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback onClose;

  const TutorialOverlayWidget({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.targetKey,
    required this.title,
    required this.description,
    required this.shape,
    required this.onNext,
    this.onBack,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    // Get widget position and size
    final RenderBox? renderBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;

    // If widget doesn't exist yet, return empty
    if (renderBox == null) {
      return const SizedBox.shrink();
    }

    final size = renderBox.size;
    final position = renderBox.localToGlobal(Offset.zero);

    // Check if widget is visible on screen
    final screenHeight = MediaQuery.of(context).size.height;
    final isVisible =
        position.dy >= 0 && position.dy + size.height <= screenHeight;

    if (!isVisible) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        // Semi-transparent overlay
        GestureDetector(
          onTap: onClose,
          child: Container(
            color: AppColors.black.withValues(alpha: 0.7),
          ),
        ),
        // Highlighted area (circle or rectangle)
        Positioned(
          left: position.dx - 10,
          top: position.dy - 10,
          child: IgnorePointer(
            child: Container(
              width: size.width + 20,
              height: size.height + 20,
              decoration: BoxDecoration(
                shape: shape == 'circle' ? BoxShape.circle : BoxShape.rectangle,
                borderRadius:
                    shape == 'rectangle' ? BorderRadius.circular(16) : null,
                border: Border.all(color: AppColors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.white.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
            ),
          ),
        ),
        // Tutorial card
        Positioned(
          left: 20,
          right: 20,
          bottom: 100,
          child: Material(
            color: CustomRoutineTheme.cardSurface(context),
            borderRadius: BorderRadius.circular(16),
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Instructions',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CustomRoutineTheme.primaryTeal(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: CustomRoutineTheme.primaryTeal(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$currentStep/$totalSteps',
                          style: GoogleFonts.poppins(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: onClose,
                        icon: Icon(
                          Icons.close,
                          color: CustomRoutineTheme.bodyText(context),
                        ),
                        iconSize: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CustomRoutineTheme.headingText(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: CustomRoutineTheme.bodyText(context),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (onBack != null)
                        TextButton(
                          onPressed: onBack,
                          child: Text('Back', style: GoogleFonts.poppins()),
                        )
                      else
                        const SizedBox(),
                      FilledButton(
                        onPressed: onNext,
                        style: FilledButton.styleFrom(
                            backgroundColor: CustomRoutineTheme.primaryTeal(context)),
                        child: Text(
                          currentStep < totalSteps ? 'Next' : 'Got it!',
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
