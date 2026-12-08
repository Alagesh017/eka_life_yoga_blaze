import 'package:flutter/material.dart';

/// White header with organic wave cut-out (matches sign-in mock).
class LoginWaveClipper extends CustomClipper<Path> {
  static Path buildWavePath(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.72);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.92,
      size.width * 0.55,
      size.height * 0.78,
    );
    path.quadraticBezierTo(
      size.width * 0.88,
      size.height * 0.62,
      size.width,
      size.height * 0.85,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  Path getClip(Size size) => buildWavePath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}