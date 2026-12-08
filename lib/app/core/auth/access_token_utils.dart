import 'dart:convert';

/// Reads standard JWT `exp` from access tokens (no signature verification).
class AccessTokenUtils {
  AccessTokenUtils._();

  static DateTime? expiryUtc(String? jwt) {
    if (jwt == null || jwt.isEmpty) return null;
    final parts = jwt.split('.');
    if (parts.length < 2) return null;
    try {
      var payload = parts[1];
      final mod = payload.length % 4;
      if (mod > 0) {
        payload += '=' * (4 - mod);
      }
      final decoded = utf8.decode(base64Url.decode(payload));
      final map = jsonDecode(decoded);
      if (map is Map && map['exp'] is num) {
        final seconds = (map['exp'] as num).toInt();
        return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
      }
    } catch (_) {}
    return null;
  }

  /// True when the access token is missing, unparsable, or expires within [margin].
  static bool isExpiredOrExpiringSoon(
    String? access, {
    Duration margin = const Duration(seconds: 60),
  }) {
    if (access == null || access.isEmpty) return true;
    final exp = expiryUtc(access);
    if (exp == null) return false;
    final threshold = DateTime.now().toUtc().add(margin);
    return !exp.isAfter(threshold);
  }
}
