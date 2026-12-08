import 'dart:io';

import 'package:flutter/material.dart';
import '../http_client_interface/request_from_uri.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/globals.dart';

void _showUpdateSnack(String title, String message) {
  final ctx = Get.key.currentContext;
  if (ctx == null) return;
  ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
    SnackBar(content: Text('$title — $message')),
  );
}

/// Play In-App Updates on Android; App Store lookup + store link on iOS.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const String _lastCheckKey = 'app_update_last_check_ms';
  static const Duration _throttle = Duration(hours: 24);

  /// Called once after app start (throttled). Does nothing if already up to date.
  Future<void> checkOnLaunch(BuildContext context,
      {bool forceCheck = false}) async {
    if (!forceCheck) {
      final last = Globals.sharedPreferences.getInt(_lastCheckKey);
      if (last != null) {
        final elapsed =
            DateTime.now().millisecondsSinceEpoch - last;
        if (elapsed < _throttle.inMilliseconds) return;
      }
    }
    await Globals.sharedPreferences.setInt(
      _lastCheckKey,
      DateTime.now().millisecondsSinceEpoch,
    );

    if (!context.mounted) return;

    if (Platform.isAndroid) {
      await _checkAndroid(context, silentIfCurrent: !forceCheck);
    } else if (Platform.isIOS) {
      await _checkIos(context, silentIfCurrent: !forceCheck);
    }
  }

  Future<void> _checkAndroid(BuildContext context,
      {required bool silentIfCurrent}) async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        if (!silentIfCurrent && context.mounted) {
          _showUpdateSnack('Updates', 'You are on the latest version.');
        }
        return;
      }
      if (!context.mounted) return;
      await InAppUpdate.performImmediateUpdate();
    } catch (e, st) {
      debugPrint('AppUpdateService Android: $e\n$st');
      if (!context.mounted) return;
      await _offerPlayStoreLink(context,
          silentIfCurrent: silentIfCurrent);
    }
  }

  Future<void> _offerPlayStoreLink(BuildContext context,
      {required bool silentIfCurrent}) async {
    final pkg = await PackageInfo.fromPlatform();
    final market =
        Uri.parse('market://details?id=${Uri.encodeComponent(pkg.packageName)}');
    final https = Uri.parse(
      'https://play.google.com/store/apps/details?id=${Uri.encodeComponent(pkg.packageName)}',
    );

    try {
      if (await canLaunchUrl(market)) {
        await launchUrl(market, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(https)) {
        await launchUrl(https, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (!silentIfCurrent && context.mounted) {
        _showUpdateSnack(
          'Updates',
          'Open the Play Store and search for Eka Life Yoga to update.',
        );
      }
    }
  }

  Future<void> _checkIos(BuildContext context,
      {required bool silentIfCurrent}) async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      final bundleId = pkg.packageName;
      final uri = Uri.parse(
        'https://itunes.apple.com/lookup?bundleId=${Uri.encodeComponent(bundleId)}',
      );
      final raw = await apiGetUri(uri, timeout: const Duration(seconds: 12));
      if (raw is! Map) {
        if (!silentIfCurrent && context.mounted) {
          _showUpdateSnack('Updates', 'Could not reach the App Store.');
        }
        return;
      }

      final map = Map<String, dynamic>.from(raw);
      final results = map['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        if (!silentIfCurrent && context.mounted) {
          _showUpdateSnack(
            'Updates',
            'App Store listing not found yet. Try again after release.',
          );
        }
        return;
      }

      final first = results.first as Map<String, dynamic>;
      final storeVersion = first['version'] as String?;
      final trackUrl = first['trackViewUrl'] as String?;
      if (storeVersion == null || trackUrl == null) return;

      if (!_isStoreNewer(storeVersion, pkg.version)) {
        if (!silentIfCurrent && context.mounted) {
          _showUpdateSnack('Updates', 'You are on the latest version.');
        }
        return;
      }

      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          title: const Text('Update available'),
          content: Text(
            'Version $storeVersion is available on the App Store.\n\n'
            'Current version: ${pkg.version}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Later'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                final u = Uri.parse(trackUrl);
                if (await canLaunchUrl(u)) {
                  await launchUrl(u, mode: LaunchMode.externalApplication);
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      );
    } catch (e, st) {
      debugPrint('AppUpdateService iOS: $e\n$st');
      if (!silentIfCurrent && context.mounted) {
        _showUpdateSnack('Updates', 'Could not check for updates.');
      }
    }
  }

  /// Compare dotted versions (e.g. 1.2.10 vs 1.2.9). Ignores suffix after '+' or '-'.
  static bool _isStoreNewer(String store, String installed) {
    final sa = _versionParts(store);
    final sb = _versionParts(installed);
    final len = sa.length > sb.length ? sa.length : sb.length;
    for (var i = 0; i < len; i++) {
      final a = i < sa.length ? sa[i] : 0;
      final b = i < sb.length ? sb[i] : 0;
      if (a != b) return a > b;
    }
    return false;
  }

  static List<int> _versionParts(String v) {
    final core = v.split('+').first.split('-').first.trim();
    return core
        .split('.')
        .map((s) => int.tryParse(s.trim()) ?? 0)
        .toList();
  }
}
