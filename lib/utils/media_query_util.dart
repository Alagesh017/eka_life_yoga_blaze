// lib/app/utils/media_query_util.dart
import 'package:flutter/material.dart';

class MediaQueryUtil {
  static double screenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;
  static double screenHeight(BuildContext context) =>
      MediaQuery.of(context).size.height;

  // Define breakpoints for small and large screens
  static const double _smallScreenBreakpoint = 600.0;
  static const double _largeScreenBreakpoint = 900.0;

  static bool isSmallScreen(BuildContext context) =>
      screenWidth(context) < _smallScreenBreakpoint;
  static bool isLargeScreen(BuildContext context) =>
      screenWidth(context) > _largeScreenBreakpoint;
}
