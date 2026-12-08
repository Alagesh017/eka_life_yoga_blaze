import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/body_shape_controller.dart';
import '../widgets/body_shape_grid_item.dart';

class BodyShapeGrid extends GetView<BodyShapeController> {
  final double pad;
  const BodyShapeGrid({super.key, required this.pad});

  @override
  Widget build(BuildContext context) {
    const double crossAxisSpacing = 16.0;
    return Obx(() {
      final shapes = controller.bodyShapes;
      return MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: GridView.builder(
          padding: EdgeInsets.only(left: pad, right: pad, bottom: 8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: crossAxisSpacing,
            mainAxisSpacing: 16,
            mainAxisExtent: 180,
          ),
          itemCount: shapes.length,
          itemBuilder: (context, index) {
            final shape = shapes[index];
            return BodyShapeGridItem(
              shape: shape,
              onTap: () => controller.selectShape(shape.name),
            );
          },
        ),
      );
    });
  }
}
