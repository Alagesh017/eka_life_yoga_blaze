// lib/features/yoga/home/data/endpoints.dart
import 'dart:io' show Platform;

const String _envBase =
    String.fromEnvironment('BASE_URL'); // e.g. http://192.168.1.45:5000
const int defaultPort = 5000;

String _defaultBase() {
  if (_envBase.isNotEmpty) return _envBase;
  if (Platform.isAndroid) {
    return 'http://10.0.2.2:$defaultPort'; // Android emulator -> host [docs]
  }
  if (Platform.isIOS) {
    return 'http://localhost:$defaultPort'; // iOS Simulator -> host
  }
  return 'http://localhost:$defaultPort'; // Desktop fallback
}

final String apiBase = _defaultBase();

// REST endpoints
final String routinesEndpoint = '$apiBase/yoga-routines/basic';
final String yogaDetailsEndpoint = '$apiBase/yoga_main';
final String updateRoutineEndpoint = '$apiBase/users/update-selected-routine';
