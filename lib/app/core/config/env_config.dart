import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppEnvironment {
  static Future<void> setup() async {
    await dotenv.load(fileName: '.env');
  }
}

class EnvConfig {
  static String get baseUrl => dotenv.env['BASE_URL'] ?? '';
  static String get imageBaseUrl => dotenv.env['imageBaseUrl'] ?? '';

  /// Partial-pose "Continue" attempts allowed per pose per local day.
  static int get yogaPoseRetryAttempts {
    final raw = dotenv.env['YOGA_POSE_RETRY_ATTEMPTS'] ?? '5';
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 1) return 5;
    return parsed.clamp(1, 50);
  }
}