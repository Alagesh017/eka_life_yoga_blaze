import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/avatar_controller.dart';

class AvatarDisplay extends GetView<AvatarController> {
  const AvatarDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    const double baseHeight = 250;
    const double baseWidth = 120;

    return Obx(() {
      final h = controller.heightValue.value;
      final w = controller.weightValue.value;
      final img = controller.avatarImage.value.isNotEmpty
          ? controller.avatarImage.value
          : (controller.gender.value == 0
              ? 'assets/images/womenavatar.png'
              : 'assets/images/manavatar.png');

      final heightScale = (h - 150) * 1.0;
      final widthScale = (w - 50) * 0.6;

      double avatarHeight = baseHeight + heightScale;
      double avatarWidth = baseWidth + widthScale;

      if (avatarHeight < baseHeight) avatarHeight = baseHeight;
      if (avatarWidth < baseWidth) avatarWidth = baseWidth;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: avatarWidth,
        height: avatarHeight,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(img),
            fit: BoxFit.contain,
          ),
        ),
      );
    });
  }
}
