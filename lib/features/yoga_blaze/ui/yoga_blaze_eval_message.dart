import '../../yoga/yoga_calculation/calculation.dart';

/// Text shown in the status card — only dart-eval / annotation output.
abstract final class YogaBlazeEvalMessage {
  static String primary() {
    final annotation = Calculation.annotation.trim();
    final type = Calculation.annotationType;
    if (type == 'false' || type == 'good') {
      if (annotation.isNotEmpty) return annotation;
    }
    return Calculation.res.trim();
  }
}
