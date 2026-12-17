import 'dart:math' as math;
import 'dart:ui' show PathOperation;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// One full down-and-up body scan; keep in sync with Ask AI minimum loader time.
const Duration kAiBodyScanCycleDuration = Duration(seconds: 4);

/// Body-scanning animation: a dot-matrix human figure with a scanner line that
/// sweeps down and back up. Dots, outline, skeleton joints and a height ruler
/// light up as the beam passes over them.
///
/// One accent colour (tealCyan) on black / white. Designed for a dark background.
/// [height] is the full height of the frame (width is derived).
class AiBodyScan extends StatefulWidget {
  const AiBodyScan({super.key, required this.height});

  final double height;

  @override
  State<AiBodyScan> createState() => _AiBodyScanState();
}

class _AiBodyScanState extends State<AiBodyScan>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late _Geometry _geo;

  @override
  void initState() {
    super.initState();
    _geo = _Geometry(widget.height);
    _c = AnimationController(vsync: this, duration: kAiBodyScanCycleDuration)
      ..repeat();
  }

  @override
  void didUpdateWidget(covariant AiBodyScan old) {
    super.didUpdateWidget(old);
    if (old.height != widget.height) _geo = _Geometry(widget.height);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(_geo.w, _geo.h),
        painter: _BodyScanPainter(anim: _c, g: _geo),
      ),
    );
  }
}

/// Everything that depends only on size: body outline, dot grid, joints, bones.
class _Geometry {
  _Geometry(this.h) {
    w = h * 0.62;
    bodyH = h * 0.84;
    scale = bodyH / 220;
    ox = (w - 100 * scale) / 2 + w * 0.03;
    oy = (h - bodyH) / 2;

    final m = Matrix4.identity()
      ..translate(ox, oy)
      ..scale(scale);
    body = _buildBody().transform(m.storage);

    // Dot-matrix fill (hex layout), only inside the body.
    final step = h * 0.0155;
    final b = body.getBounds();
    var row = 0;
    for (double y = b.top; y <= b.bottom; y += step * 0.866) {
      final off = row.isOdd ? step / 2 : 0.0;
      for (double x = b.left + off; x <= b.right; x += step) {
        if (body.contains(Offset(x, y))) {
          dx.add(x);
          dy.add(y);
          phase.add(((math.sin(x * 12.9898 + y * 78.233) * 43758.5453) % 1.0).abs() *
              math.pi *
              2);
        }
      }
      row++;
    }

    // Joints (design space -> frame space)
    Offset j(double x, double y) => Offset(ox + x * scale, oy + y * scale);
    joints = [
      j(50, 16), // 0 head
      j(50, 38), // 1 neck
      j(30, 45), // 2 shoulder L
      j(70, 45), // 3 shoulder R
      j(19, 80), // 4 elbow L
      j(81, 80), // 5 elbow R
      j(14, 114), // 6 wrist L
      j(86, 114), // 7 wrist R
      j(50, 112), // 8 pelvis
      j(42, 120), // 9 hip L
      j(58, 120), // 10 hip R
      j(40, 165), // 11 knee L
      j(60, 165), // 12 knee R
      j(40, 206), // 13 ankle L
      j(60, 206), // 14 ankle R
    ];
    bones = const [
      [0, 1], [1, 2], [1, 3], [2, 4], [3, 5], [4, 6], [5, 7],
      [1, 8], [8, 9], [8, 10], [9, 11], [10, 12], [11, 13], [12, 14],
    ];
  }

  final double h;
  late final double w, bodyH, scale, ox, oy;
  late final Path body;
  final List<double> dx = [], dy = [], phase = [];
  late final List<Offset> joints;
  late final List<List<int>> bones;

  static Path _u(Path a, Path b) => Path.combine(PathOperation.union, a, b);

  static Path _capsule(Offset a, Offset b, double ra, double rb) {
    final d = b - a;
    final len = d.distance;
    final n = Offset(-d.dy, d.dx) / len;
    return Path()
      ..addOval(Rect.fromCircle(center: a, radius: ra))
      ..addOval(Rect.fromCircle(center: b, radius: rb))
      ..addPolygon([a + n * ra, b + n * rb, b - n * rb, a - n * ra], true);
  }

  /// Body in a 100 x 220 design space.
  static Path _buildBody() {
    var p = Path()..addOval(Rect.fromCircle(center: const Offset(50, 16), radius: 11));

    p = _u(
      p,
      Path()
        ..addRRect(
          RRect.fromLTRBR(45, 26, 55, 40, const Radius.circular(3)),
        ),
    );

    // Torso
    final torso = Path()
      ..moveTo(30, 43)
      ..quadraticBezierTo(50, 36, 70, 43)
      ..cubicTo(72, 60, 66, 80, 64, 100)
      ..cubicTo(66, 108, 68, 114, 67, 122)
      ..lineTo(33, 122)
      ..cubicTo(32, 114, 34, 108, 36, 100)
      ..cubicTo(34, 80, 28, 60, 30, 43)
      ..close();
    p = _u(p, torso);

    for (final mirror in [false, true]) {
      double x(double v) => mirror ? 100 - v : v;

      // Arm
      p = _u(p, _capsule(Offset(x(29), 46), Offset(x(19), 80), 6, 4.6));
      p = _u(p, _capsule(Offset(x(19), 80), Offset(x(14), 114), 4.6, 3.4));
      p = _u(
        p,
        Path()..addOval(Rect.fromCircle(center: Offset(x(13), 120), radius: 3.8)),
      );

      // Leg
      p = _u(p, _capsule(Offset(x(42), 120), Offset(x(40), 165), 9.5, 6.8));
      p = _u(p, _capsule(Offset(x(40), 165), Offset(x(40), 206), 6.8, 4.2));
      p = _u(
        p,
        Path()
          ..addOval(
            Rect.fromCenter(center: Offset(x(36), 211), width: 16, height: 8),
          ),
      );
    }
    return p;
  }
}

class _BodyScanPainter extends CustomPainter {
  _BodyScanPainter({required this.anim, required this.g}) : super(repaint: anim);

  final Animation<double> anim;
  final _Geometry g;

  static const double _tau = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final h = g.h;
    final w = g.w;
    final teal = AppColors.tealCyan;

    // Scanner position: eased down (first half) then up (second half).
    final pos = 0.5 - 0.5 * math.cos(t * _tau);
    final dir = t < 0.5 ? 1.0 : -1.0;
    final margin = h * 0.03;
    final top = g.oy - margin;
    final bottom = g.oy + g.bodyH + margin;
    final scanY = top + (bottom - top) * pos;

    // How far the beam has moved past [y], in body heights (>0 = already passed).
    double behind(double y) => (scanY - y) * dir / g.bodyH;
    double lightAt(double y) {
      final b = behind(y);
      return b > 0 ? math.exp(-b * 6.5) : math.exp(b * 55);
    }

    // ---- Floor ring under the feet ----
    final floorC = Offset(w / 2 + w * 0.03, g.oy + g.bodyH + h * 0.012);
    canvas.drawOval(
      Rect.fromCenter(center: floorC, width: h * 0.40, height: h * 0.045),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = teal.withValues(alpha: 0.22 + 0.10 * math.sin(t * _tau * 2)),
    );

    // ---- Height ruler (left) ----
    final rx = g.ox + 8 * g.scale - h * 0.06;
    final tick = Paint()..strokeCap = StrokeCap.round;
    const ticks = 21;
    for (var i = 0; i < ticks; i++) {
      final y = g.oy + g.bodyH * i / (ticks - 1);
      final long = i % 5 == 0;
      final near = math.exp(-math.pow((y - scanY) / (h * 0.05), 2).toDouble());
      tick
        ..strokeWidth = long ? 1.4 : 1
        ..color = Color.lerp(Colors.white, teal, near)!
            .withValues(alpha: 0.20 + 0.65 * near);
      final len = h * (long ? 0.026 : 0.014) * (1 + 0.5 * near);
      canvas.drawLine(Offset(rx, y), Offset(rx + len, y), tick);
    }
    canvas.drawLine(
      Offset(rx, g.oy),
      Offset(rx, g.oy + g.bodyH),
      Paint()
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.14),
    );

    // ---- Dot-matrix body ----
    final dot = Paint();
    final baseR = h * 0.0034;
    for (var i = 0; i < g.dx.length; i++) {
      final l = lightAt(g.dy[i]);
      final tw = 0.9 + 0.1 * math.sin(t * _tau * 3 + g.phase[i]);
      dot.color = Color.lerp(Colors.white, teal, math.min(1.0, l * 1.3))!
          .withValues(alpha: ((0.26 + 0.74 * l) * tw).clamp(0.0, 1.0));
      canvas.drawCircle(Offset(g.dx[i], g.dy[i]), baseR * (1 + 1.0 * l), dot);
    }

    // ---- Skeleton bones ----
    final bone = Paint()..strokeWidth = 1;
    final lit = [for (final j in g.joints) _joint(behind(j.dy))];
    for (final b in g.bones) {
      final k = math.min(lit[b[0]], lit[b[1]]);
      bone.color = Color.lerp(Colors.white, teal, k)!
          .withValues(alpha: 0.07 + 0.55 * k);
      canvas.drawLine(g.joints[b[0]], g.joints[b[1]], bone);
    }

    // ---- Outline (dim) + glowing part near the beam ----
    canvas.drawPath(
      g.body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.20),
    );
    final bandA = dir > 0 ? scanY - h * 0.12 : scanY - h * 0.02;
    final bandB = dir > 0 ? scanY + h * 0.02 : scanY + h * 0.12;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, bandA, w, bandB));
    canvas.drawPath(
      g.body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = teal.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      g.body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.restore();

    // ---- Beam: soft trail behind the line ----
    final trail = h * 0.13;
    final trailRect = dir > 0
        ? Rect.fromLTRB(0, scanY - trail, w, scanY)
        : Rect.fromLTRB(0, scanY, w, scanY + trail);
    final trailShader = LinearGradient(
      begin: dir > 0 ? Alignment.topCenter : Alignment.bottomCenter,
      end: dir > 0 ? Alignment.bottomCenter : Alignment.topCenter,
      colors: [teal.withValues(alpha: 0), teal.withValues(alpha: 0.20)],
    ).createShader(trailRect);
    canvas.drawRect(trailRect, Paint()..shader = trailShader);

    // Stronger light on the body itself
    canvas.save();
    canvas.clipPath(g.body);
    canvas.drawRect(
      trailRect,
      Paint()
        ..shader = LinearGradient(
          begin: dir > 0 ? Alignment.topCenter : Alignment.bottomCenter,
          end: dir > 0 ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [teal.withValues(alpha: 0), teal.withValues(alpha: 0.28)],
        ).createShader(trailRect),
    );
    canvas.restore();

    // ---- Scan line ----
    final x0 = h * 0.045;
    final x1 = w - h * 0.045;
    final lineRect = Rect.fromLTRB(x0, scanY - 1, x1, scanY + 1);
    canvas.drawLine(
      Offset(x0, scanY),
      Offset(x1, scanY),
      Paint()
        ..strokeWidth = 7
        ..color = teal.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawLine(
      Offset(x0, scanY),
      Offset(x1, scanY),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            teal.withValues(alpha: 0),
            teal,
            Colors.white,
            teal,
            teal.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
        ).createShader(lineRect),
    );
    // Marker on the ruler
    canvas.drawCircle(Offset(rx, scanY), 2.6, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(rx, scanY),
      6,
      Paint()
        ..color = teal.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // ---- Joints: markers with a ripple once the beam has passed ----
    final jp = Paint();
    for (var i = 0; i < g.joints.length; i++) {
      final j = g.joints[i];
      final b = behind(j.dy);
      final k = lit[i];

      if (b > 0) {
        final ring = h * (0.008 + 0.024 * (1 - math.exp(-b * 9)));
        canvas.drawCircle(
          j,
          ring,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = teal.withValues(alpha: 0.75 * math.exp(-b * 7)),
        );
      }
      jp.color = Color.lerp(Colors.white, teal, k)!
          .withValues(alpha: 0.30 + 0.70 * k);
      canvas.drawCircle(j, h * 0.0048 * (1 + 0.5 * k), jp);
    }

    // ---- Corner brackets ----
    final br = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.45);
    final len = h * 0.05;
    const inset = 1.0;
    final corners = [
      [Offset(inset, inset), 1.0, 1.0],
      [Offset(w - inset, inset), -1.0, 1.0],
      [Offset(inset, h - inset), 1.0, -1.0],
      [Offset(w - inset, h - inset), -1.0, -1.0],
    ];
    for (final c in corners) {
      final o = c[0] as Offset;
      final sx = c[1] as double;
      final sy = c[2] as double;
      canvas.drawPath(
        Path()
          ..moveTo(o.dx + sx * len, o.dy)
          ..lineTo(o.dx, o.dy)
          ..lineTo(o.dx, o.dy + sy * len),
        br,
      );
    }
  }

  double _joint(double b) => b > 0 ? math.exp(-b * 3.5) : 0.0;

  @override
  bool shouldRepaint(covariant _BodyScanPainter old) => old.g != g;
}