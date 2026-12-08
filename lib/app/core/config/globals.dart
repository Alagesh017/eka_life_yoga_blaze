import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide singletons initialized before [runApp].
class Globals {
  Globals._();

  static late SharedPreferences sharedPreferences;
  static late Connectivity connectivity;

  static final GlobalKey<NavigatorState> materialKey =
      GlobalKey<NavigatorState>();

  static BuildContext? get context => materialKey.currentContext;

  static Future<void> initializeAll() async {
    sharedPreferences = await SharedPreferences.getInstance();
    connectivity = Connectivity();
  }
}