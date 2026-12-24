import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';

const String kYogaPoseImageBase =
    'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

String resolveYogaPoseImageUrl(String raw) {
  final path = raw.trim();
  if (path.isEmpty) return '';
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  return '$kYogaPoseImageBase${path.replaceFirst(RegExp(r'^/+'), '')}';
}

class YogaPoseReferenceImage extends StatelessWidget {
  const YogaPoseReferenceImage({
    super.key,
    required this.imageUrl,
    this.fullScreen = false,
  });

  final String imageUrl;
  final bool fullScreen;

  @override
  Widget build(BuildContext context) {
    final placeholder = Center(
      child: Icon(
        Icons.self_improvement_rounded,
        color: fullScreen ? AppColors.grey600 : AppColors.white70,
        size: fullScreen ? 72 : 48,
      ),
    );
    final url = imageUrl.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      return placeholder;
    }
    final image = Image.network(
      url,
      fit: BoxFit.contain,
      width: fullScreen ? double.infinity : null,
      height: fullScreen ? double.infinity : null,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
    if (fullScreen) return image;
    return Opacity(opacity: 0.85, child: image);
  }
}
