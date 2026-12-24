import 'dart:ui';

/// RGB mean luma (BT.601) — matches native sampling logic for tests.
double estimateMeanLumaFromPixels(List<Color> samples) {
  if (samples.isEmpty) return 0;
  var sum = 0.0;
  for (final c in samples) {
    sum += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
  }
  return sum / samples.length;
}

bool shouldBypassLowLightEnhancement({
  required double meanLuma,
  required double bypassAboveLuma,
}) =>
    meanLuma >= bypassAboveLuma;