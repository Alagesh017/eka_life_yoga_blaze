import '../../../app/core/config/globals.dart';

class Service {
  static Future<void> saveSelectedShape(String shape) async {
    await Globals.sharedPreferences.setString('selectedShape', shape);
  }

  static Future<void> saveGender(String gender) async {
    await Globals.sharedPreferences.setString('gender', gender);
  }
}
