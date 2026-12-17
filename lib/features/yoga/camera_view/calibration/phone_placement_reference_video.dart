import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PhonePlacementReferenceVideo extends StatefulWidget {
  const PhonePlacementReferenceVideo({
    super.key,
    required this.blendColor,
  });

  final Color blendColor;

  /// Updated placement reference clip (bundled under assets/video/).
  static const assetPath = 'assets/video/placement.mp4';

  @override
  State<PhonePlacementReferenceVideo> createState() =>
      _PhonePlacementReferenceVideoState();
}

class _PhonePlacementReferenceVideoState
    extends State<PhonePlacementReferenceVideo> {
  VideoPlayerController? _controller;
  var _ready = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    final controller = VideoPlayerController.asset(
      PhonePlacementReferenceVideo.assetPath,
      videoPlayerOptions:  VideoPlayerOptions(
        mixWithOthers: true,
        allowBackgroundPlayback: false,
      ),
    );
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setVolume(0);
      await controller.setLooping(true);
      setState(() => _ready = true);
      await controller.play();
    } catch (e) {
      await controller.dispose();
      _controller = null;
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blend = widget.blendColor;

    if (_error != null) {
      return ColoredBox(
        color: blend,
        child: Center(
          child: Text(
            'Could not load placement video',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
          ),
        ),
      );
    }

    final controller = _controller;
    if (!_ready || controller == null || !controller.value.isInitialized) {
      return ColoredBox(
        color: blend,
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return _StableCoverVideoPlayer(
      controller: controller,
      blendColor: blend,
    );
  }
}

/// Measures once, never rebuilds the [VideoPlayer] child on layout ticks.
class _StableCoverVideoPlayer extends StatefulWidget {
  const _StableCoverVideoPlayer({
    required this.controller,
    required this.blendColor,
  });

  final VideoPlayerController controller;
  final Color blendColor;

  @override
  State<_StableCoverVideoPlayer> createState() =>
      _StableCoverVideoPlayerState();
}

class _StableCoverVideoPlayerState extends State<_StableCoverVideoPlayer> {
  Size? _displaySize;
  late final Widget _player;

  @override
  void initState() {
    super.initState();
    _player = VideoPlayer(widget.controller);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureOnce());
  }

  @override
  void didUpdateWidget(covariant _StableCoverVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _displaySize = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureOnce());
    }
  }

  void _measureOnce() {
    if (!mounted || _displaySize != null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureOnce());
      return;
    }
    final aspect = widget.controller.value.aspectRatio;
    if (aspect <= 0) return;

    final target = box.size;
    var w = target.width;
    var h = w / aspect;
    if (h < target.height) {
      final scale = target.height / h;
      w *= scale;
      h = target.height;
    }

    setState(() => _displaySize = Size(w, h));
  }

  @override
  Widget build(BuildContext context) {
    final blend = widget.blendColor;
    final size = _displaySize;

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          ColoredBox(color: blend),
          if (size != null)
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: RepaintBoundary(child: _player),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 88,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      blend.withValues(alpha: 0),
                      blend.withValues(alpha: 0.55),
                      blend,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}