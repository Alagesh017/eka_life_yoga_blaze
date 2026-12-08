import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../../../../styles/themes/app_colors.dart';
import '../../controller/yoga_detail_controller.dart';

class MediaDisplay extends StatelessWidget {
  final String? controllerTag;

  const MediaDisplay({super.key, this.controllerTag});

  YogaDetailController? _tryController() {
    final tag = controllerTag;
    if (tag != null && tag.isNotEmpty) {
      if (!Get.isRegistered<YogaDetailController>(tag: tag)) {
        return null;
      }
      return Get.find<YogaDetailController>(tag: tag);
    }
    if (!Get.isRegistered<YogaDetailController>()) {
      return null;
    }
    return Get.find<YogaDetailController>();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final controller = _tryController();
      if (controller == null) {
        return const SizedBox.shrink();
      }
      final Uint8List? thumb = controller.videoThumbnail.value;
      final VideoPlayerController? vctrl = controller.videoController.value;

      return Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.grey100,
            ),
            clipBehavior: Clip.hardEdge,
            child: AspectRatio(
              aspectRatio: (vctrl?.value.isInitialized == true)
                  ? vctrl!.value.aspectRatio
                  : (16 / 9),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (vctrl?.value.isInitialized == true) ...[
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => controller.toggleVideoPlayPause(),
                      child: VideoPlayer(vctrl!),
                    ),
                  ] else if (thumb != null) ...[
                    Image.memory(thumb, fit: BoxFit.cover),
                  ] else ...[
                    // placeholder image
                    Container(
                      color: AppColors.grey200,
                      child: const Center(
                        child: Icon(Icons.image,
                            size: 56, color: AppColors.grey600),
                      ),
                    ),
                  ],
                  // buffering indicator
                  if (controller.isBuffering.value)
                    const Center(child: CircularProgressIndicator()),
                  // show error overlay if video failed to load
                  if (controller.videoError.value != null)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          controller.videoError.value!,
                          style: const TextStyle(color: AppColors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}
