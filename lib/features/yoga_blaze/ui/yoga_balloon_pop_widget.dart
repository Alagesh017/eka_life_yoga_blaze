import 'package:flutter/material.dart';

/// Balloon in the top-right — tap or double-tap (or two pointers) to advance.
class YogaBalloonPopWidget extends StatefulWidget {
  const YogaBalloonPopWidget({super.key, required this.onPop});

  final VoidCallback onPop;

  @override
  State<YogaBalloonPopWidget> createState() => _YogaBalloonPopWidgetState();
}

class _YogaBalloonPopWidgetState extends State<YogaBalloonPopWidget>
    with TickerProviderStateMixin {
  late final AnimationController _bobController;
  late final Animation<double> _bobAnim;
  late final AnimationController _popController;
  late final Animation<double> _popScale;
  late final Animation<double> _popOpacity;

  bool _popping = false;
  final Set<int> _activePointers = {};

  static const List<Color> _balloonColors = [
    Color(0xFFE53935),
    Color(0xFF8E24AA),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFB8C00),
  ];
  late final Color _balloonColor;

  @override
  void initState() {
    super.initState();
    _balloonColor =
        _balloonColors[DateTime.now().millisecond % _balloonColors.length];

    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _bobAnim = Tween<double>(begin: -10.0, end: 10.0).animate(
      CurvedAnimation(parent: _bobController, curve: Curves.easeInOut),
    );

    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 1.5, end: 0.0), weight: 65),
    ]).animate(CurvedAnimation(parent: _popController, curve: Curves.easeIn));
    _popOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _popController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _bobController.dispose();
    _popController.dispose();
    super.dispose();
  }

  void _triggerPop() {
    if (_popping) return;
    setState(() => _popping = true);
    _bobController.stop();
    _popController.forward().then((_) {
      if (mounted) widget.onPop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_bobAnim, _popScale]),
      builder: (context, _) {
        final offset = _popping ? 0.0 : _bobAnim.value;
        final scale = _popping ? _popScale.value : 1.0;
        final opacity = _popping ? _popOpacity.value : 1.0;
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, offset),
            child: Transform.scale(
              scale: scale,
              child: Listener(
                onPointerDown: (e) {
                  _activePointers.add(e.pointer);
                  if (_activePointers.length >= 2) _triggerPop();
                },
                onPointerUp: (e) => _activePointers.remove(e.pointer),
                onPointerCancel: (e) => _activePointers.remove(e.pointer),
                child: GestureDetector(
                  onTap: _triggerPop,
                  onDoubleTap: _triggerPop,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          '🤚 Right wrist to pop!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 64,
                            height: 80,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(-0.3, -0.4),
                                radius: 0.85,
                                colors: [
                                  _balloonColor.withValues(alpha: 0.85),
                                  _balloonColor,
                                ],
                              ),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(36),
                                topRight: Radius.circular(36),
                                bottomLeft: Radius.circular(36),
                                bottomRight: Radius.circular(28),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _balloonColor.withValues(alpha: 0.5),
                                  blurRadius: 14,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Text('🧘', style: TextStyle(fontSize: 22)),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 12,
                            child: Container(
                              width: 13,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -5,
                            child: Container(
                              width: 8,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _balloonColor,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -32,
                            child: Container(
                              width: 1.5,
                              height: 28,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
