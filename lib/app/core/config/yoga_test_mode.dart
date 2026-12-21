import 'env_config.dart';

/// Local QA flag from `.env` — not the server `is_test_user` account flag.
abstract final class YogaTestMode {
  static bool get enabled => EnvConfig.yogaTestMode;
}