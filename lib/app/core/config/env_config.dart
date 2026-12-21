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

  /// When true, ignore [yogaPoseRetryAttempts] and per-day incomplete locks.
  static bool get yogaTestMode => _envFlag('YOGA_TEST_MODE');

  static bool _envFlag(String key) {
    final v = (dotenv.env[key] ?? '').trim().toLowerCase();
    return v == 'true' || v == '1' || v == 'yes';
  }
}