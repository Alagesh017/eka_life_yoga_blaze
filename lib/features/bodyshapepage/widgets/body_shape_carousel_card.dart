import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/profile_flow_theme.dart';
import '../model/body_shape_model.dart';

class BodyShapeCarouselCard extends StatelessWidget {
  const BodyShapeCarouselCard({
    super.key,
    required this.shape,
    required this.isActive,
  });

  final BodyShape shape;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Square card sized to slide width so square assets fill the frame.
        final side = math.min(
          constraints.maxWidth,
          constraints.maxHeight,
        ).clamp(0.0, double.infinity);

        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: _SquareImageCard(
              shape: shape,
              isActive: isActive,
            ),
          ),
        );
      },
    );
  }
}

class _SquareImageCard extends StatelessWidget {
  const _SquareImageCard({
    required this.shape,
    required this.isActive,
  });

  final BodyShape shape;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ProfileFlowTheme.cardShadow(context),
            blurRadius: isActive ? 18 : 12,
            offset: Offset(0, isActive ? 8 : 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: ProfileFlowTheme.pageBackground(context)),
            Hero(
              tag: 'body_shape_${shape.image}',
              child: Image.asset(
                shape.image,
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.center,
                errorBuilder: (_, __, ___) => ColoredBox(
                  color: ProfileFlowTheme.cardSurface(context),
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: ProfileFlowTheme.mutedText(context),
                    size: 48,
                  ),
                ),
              ),
            ),
            if (isActive)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.12),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 12,
              bottom: 12,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 200),
                scale: isActive ? 1 : 0.92,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isActive ? 1 : 0.55,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive
                            ? ProfileFlowTheme.selectedSegmentFill(context)
                            : ProfileFlowTheme.border(context),
                        width: isActive ? 2 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        isActive
                            ? Icons.check_rounded
                            : Icons.crop_portrait_rounded,
                        size: 20,
                        color: isActive
                            ? ProfileFlowTheme.selectedSegmentFill(context)
                            : ProfileFlowTheme.mutedText(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}