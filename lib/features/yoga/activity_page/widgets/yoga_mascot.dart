// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// A small animated flat-style character giving a thumbs up, drawn
/// entirely with CustomPainter — no Lottie/Rive files, no extra
/// packages. Switches its outfit/hair between "male" and "female"
/// based on [gender] ("Male"/"Female", case-insensitive).
///
/// Because it's an actual Flutter animation (a looping bob + arm
/// wave), it looks alive in the share-sheet preview. When the card
/// is captured to a PNG for sharing, whatever frame is showing at
/// that moment is what gets saved — which is fine, since it always
/// lands mid-cheer with the arm raised.
class YogaMascot extends StatefulWidget {
  final String? gender;
  final double size;

  const YogaMascot({super.key, this.gender, this.size = 160});

  @override
  State<YogaMascot> createState() => _YogaMascotState();
}

class _YogaMascotState extends State<YogaMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isMale => (widget.gender ?? '').trim().toLowerCase() == 'male';

  @override
  Widget build(BuildContext context) {
    final height = widget.size * (260 / 200);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final eased = Curves.easeInOut.transform(_controller.value);
        final bob = 6 * eased;
        final armWiggle = 0.22 * eased;
        return Transform.translate(
          offset: Offset(0, -bob),
          child: CustomPaint(
            size: Size(widget.size, height),
            painter: _MascotPainter(isMale: _isMale, armAngle: armWiggle),
          ),
        );
      },
    );
  }
}

class _MascotPainter extends CustomPainter {
  final bool isMale;
  final double armAngle;

  _MascotPainter({required this.isMale, required this.armAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 200;
    final sy = size.height / 260;
    canvas.save();
    canvas.scale(sx, sy);

    const skin = Color(0xFFFFD9B0);
    final outfitTop = isMale ? const Color(0xFF4C9AFF) : const Color(0xFFFF7EB6);
    final outfitBottom =
        isMale ? const Color(0xFF2F3B52) : const Color(0xFF6C4CFF);
    final hairColor = isMale ? const Color(0xFF3A2A1E) : const Color(0xFF2B1B12);

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 246), width: 92, height: 16),
      Paint()..color = Colors.black.withOpacity(0.16),
    );

    // Legs
    final legPaint = Paint()..color = outfitBottom;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(78, 168, 18, 66), const Radius.circular(10)),
      legPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(104, 168, 18, 66), const Radius.circular(10)),
      legPaint,
    );

    // Shoes
    final shoePaint = Paint()..color = Colors.white;
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(87, 236), width: 26, height: 14),
        shoePaint);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(113, 236), width: 26, height: 14),
        shoePaint);

    // Torso
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(72, 108, 56, 68), const Radius.circular(24)),
      Paint()..color = outfitTop,
    );

    // Resting arm (left, on hip)
    final armPaint = Paint()..color = skin;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(64, 118, 14, 46), const Radius.circular(8)),
      armPaint,
    );
    canvas.drawCircle(const Offset(71, 168), 9, armPaint);

    // Raised thumbs-up arm (right), rotates around the shoulder
    canvas.save();
    const shoulder = Offset(129, 120);
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(-0.9 + armAngle);
    canvas.translate(-shoulder.dx, -shoulder.dy);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(122, 78, 14, 46), const Radius.circular(8)),
      armPaint,
    );
    canvas.drawCircle(const Offset(129, 74), 10, armPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(125, 58, 8, 18), const Radius.circular(4)),
      armPaint,
    );
    canvas.restore();

    // Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(93, 96, 14, 16), const Radius.circular(6)),
      Paint()..color = skin,
    );

    // Hair (back layer, female only — shows as a frame behind the face)
    if (!isMale) {
      canvas.drawCircle(const Offset(100, 72), 29, Paint()..color = hairColor);
    }

    // Head
    canvas.drawCircle(const Offset(100, 76), 26, Paint()..color = skin);

    // Hair (front layer — bangs / short crop)
    final hairPaint = Paint()..color = hairColor;
    if (isMale) {
      final hairPath = Path()
        ..moveTo(74, 68)
        ..quadraticBezierTo(100, 38, 126, 68)
        ..quadraticBezierTo(100, 52, 74, 68)
        ..close();
      canvas.drawPath(hairPath, hairPaint);
    } else {
      final bangs = Path()
        ..moveTo(76, 66)
        ..quadraticBezierTo(100, 44, 124, 66)
        ..quadraticBezierTo(100, 58, 76, 66)
        ..close();
      canvas.drawPath(bangs, hairPaint);

      final ponytail = Path()
        ..moveTo(126, 64)
        ..quadraticBezierTo(150, 76, 140, 106)
        ..quadraticBezierTo(130, 92, 122, 72)
        ..close();
      canvas.drawPath(ponytail, hairPaint);
    }

    // Face
    final facePaint = Paint()..color = const Color(0xFF33241A);
    canvas.drawCircle(const Offset(91, 78), 2.6, facePaint);
    canvas.drawCircle(const Offset(109, 78), 2.6, facePaint);
    final smile = Path()
      ..moveTo(90, 88)
      ..quadraticBezierTo(100, 96, 110, 88);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF33241A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    final blushPaint = Paint()..color = const Color(0xFFFF9E9E).withOpacity(0.5);
    canvas.drawCircle(const Offset(84, 84), 4, blushPaint);
    canvas.drawCircle(const Offset(116, 84), 4, blushPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) {
    return oldDelegate.armAngle != armAngle || oldDelegate.isMale != isMale;
  }
}
