import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class SocialAuthPlatformService extends GetxService {
  static const MethodChannel _channel =
      MethodChannel('com.dce.educer/social_auth');

  // Normalize native maps to a consistent shape the app expects.
  Map<String, dynamic> _normalizeUser(Map<String, dynamic> m) {
    return {
      'id': m['id'] ?? m['userId'] ?? m['uid'] ?? m['sub'],
      'email': m['email'],
      'displayName': m['displayName'] ?? m['name'],
      'photoUrl': m['photoUrl'] ?? m['avatar'] ?? m['picture'],
      'idToken': m['idToken'] ?? m['token'] ?? m['identityToken'],
    };
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Sign in with Google (Android only)
  Future<Map<String, dynamic>?> signInWithGoogle() async {
    if (!_isAndroid) return null; // Guard non-Android calls. 
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('signInWithGoogle');
      if (result == null) return null;
      return _normalizeUser(result);
    } on PlatformException catch (e) {
      final errorCode = e.code;
      final errorMessage = e.message ?? 'Unknown error';

      String userFriendlyMessage = errorMessage;
      if (errorCode == 'SIGN_IN_CANCELLED' || errorCode == 'CANCELED') {
        userFriendlyMessage = 'Google Sign In was canceled.';
      } else if (errorCode == 'SIGN_IN_FAILED') {
        userFriendlyMessage = 'Google Sign In failed. Please try again.';
      } else if (errorCode == 'FIREBASE_AUTH_FAILED') {
        userFriendlyMessage =
            'Google account selected, but Firebase authentication failed.';
      } else if (errorCode == 'FIREBASE_TOKEN_FAILED') {
        userFriendlyMessage =
            'Signed in, but failed to fetch Firebase token. Please retry.';
      }

      debugPrint('Google Sign In Error [$errorCode]: $errorMessage');
      throw PlatformException(
        code: errorCode,
        message: userFriendlyMessage,
        details: e.details,
      );
    }
  }

  /// Sign in with Apple (iOS only)
  Future<Map<String, dynamic>?> signInWithApple() async {
    if (!_isIOS) return null; // Guard non-iOS calls. 
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('signInWithApple');
      if (result == null) return null;
      return _normalizeUser(result);
    } on PlatformException catch (e) {
      // Provide more helpful error messages based on error code
      final errorCode = e.code;
      final errorMessage = e.message ?? 'Unknown error';
      
      String userFriendlyMessage = errorMessage;
      
      if (errorCode == 'ERROR_UNKNOWN' || errorMessage.contains('error 1000')) {
        userFriendlyMessage = 
            'Apple Sign In configuration error. Please ensure Sign in with Apple is properly configured in your app settings.';
      } else if (errorCode == 'ERROR_CANCELED') {
        userFriendlyMessage = 'Apple Sign In was canceled.';
      } else if (errorCode == 'ERROR_INVALID_RESPONSE') {
        userFriendlyMessage = 'Apple Sign In failed due to an invalid response. Please try again.';
      } else if (errorCode == 'ERROR_NOT_HANDLED') {
        userFriendlyMessage = 'Apple Sign In request could not be processed. Please try again.';
      } else if (errorCode == 'ERROR_FAILED') {
        userFriendlyMessage = 'Apple Sign In authorization failed. Please try again.';
      }
      
      debugPrint('Apple Sign In Error [$errorCode]: $errorMessage');
      
      // Create a new PlatformException with the user-friendly message
      throw PlatformException(
        code: errorCode,
        message: userFriendlyMessage,
        details: e.details,
      );
    }
  }

  /// Sign out from social auth
  Future<void> signOut() async {
    try {
      await _channel
          .invokeMethod<void>('signOut'); // Typed void call. 
    } on PlatformException catch (e) {
      debugPrint(
          'Sign Out Error: ${e.message}'); // Handle platform errors. 
      rethrow;
    }
  }
}
