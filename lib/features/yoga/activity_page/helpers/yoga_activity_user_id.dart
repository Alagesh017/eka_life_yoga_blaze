import '../../../../app/core/config/globals.dart';

/// Same user id used for POST /yoga_data_main and GET activity history.
String resolveYogaActivityUserId() {
  final candidates = [
    Globals.sharedPreferences.getString('user_id'),
    Globals.sharedPreferences.getString('uid'),
    Globals.sharedPreferences.getString('userId'),
    Globals.sharedPreferences.getString('email'),
  ];
  for (final raw in candidates) {
    final id = raw?.trim() ?? '';
    if (id.isNotEmpty) return id;
  }
  return '';
}