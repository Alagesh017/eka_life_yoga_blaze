import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/body_shape_controller.dart';
import 'body_shape_carousel_card.dart';

/// Owns [PageController] so it is never shared across rebuilds / theme changes.
class BodyShapeCarousel extends StatefulWidget {
  const BodyShapeCarousel({super.key});

  @override
  State<BodyShapeCarousel> createState() => _BodyShapeCarouselState();
}

class _BodyShapeCarouselState extends State<BodyShapeCarousel> {
  static const int _shapeCount = 4;

  late final PageController _pageController;
  late final BodyShapeController _flow;
  Worker? _goToWorker;

  @override
  void initState() {
    super.initState();
    _flow = Get.find<BodyShapeController>();
    _pageController = PageController(
      viewportFraction: 0.8,
      initialPage: _flow.carouselPageIndex.value,
    );

    _goToWorker = ever<int?>(_flow.carouselGoTo, _handleGoTo);

    SchedulerBinding.instance.addPostFrameCallback((_) => _settleInitialPage());
  }

  Future<void> _settleInitialPage() async {
    if (!mounted || !_pageController.hasClients) return;
    final target = _flow.carouselPageIndex.value;
    _pageController.jumpToPage(target);
  }

  Future<void> _handleGoTo(int? target) async {
    if (target == null || !mounted || !_pageController.hasClients) return;
    final clamped = target.clamp(0, _shapeCount - 1);
    final current = _pageController.page?.round() ?? _flow.carouselPageIndex.value;
    if (current == clamped) {
      _pageController.jumpToPage(clamped);
    } else {
      await _pageController.animateToPage(
        clamped,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    _flow.onCarouselPageChanged(clamped);
    _flow.clearCarouselGoTo();
  }

  @override
  void dispose() {
    _goToWorker?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      clipBehavior: Clip.hardEdge,
      controller: _pageController,
      itemCount: _shapeCount,
      onPageChanged: (index) {
        HapticFeedback.selectionClick();
        _flow.onCarouselPageChanged(index);
      },
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              double scale = 1;
              double opacity = 1;
              final positioned = _pageController.position.haveDimensions;
              final page = positioned
                  ? (_pageController.page ??
                      _flow.carouselPageIndex.value.toDouble())
                  : _flow.carouselPageIndex.value.toDouble();
              final delta = (page - index).abs().clamp(0.0, 1.0);
              scale = 1 - delta * 0.08;
              opacity = 1 - delta * 0.4;
              return Opacity(
                opacity: opacity,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.center,
                  child: child,
                ),
              );
            },
            child: Obx(() {
              final shapes = _flow.bodyShapes;
              if (index >= shapes.length) {
                return const SizedBox.shrink();
              }
              final shape = shapes[index];
              return BodyShapeCarouselCard(
                shape: shape,
                isActive: index == _flow.carouselPageIndex.value,
              );
            }),
          ),
        );
      },
    );
  }
}