import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Device/session metadata for Phase 16 reports (best-effort).
class DeviceValidationMetadata {
  const DeviceValidationMetadata({
    required this.platform,
    this.androidModel,
    this.androidVersion,
    this.androidSdk,
    this.iosModel,
    this.iosVersion,
    this.isPhysicalDevice,
  });

  final String platform;
  final String? androidModel;
  final String? androidVersion;
  final int? androidSdk;
  final String? iosModel;
  final String? iosVersion;
  final bool? isPhysicalDevice;

  static Future<DeviceValidationMetadata> capture() async {
    final plugin = DeviceInfoPlugin();
    if (kIsWeb) {
      return const DeviceValidationMetadata(platform: 'web');
    }
    if (Platform.isAndroid) {
      final a = await plugin.androidInfo;
      return DeviceValidationMetadata(
        platform: 'android',
        androidModel: '${a.manufacturer} ${a.model}',
        androidVersion: a.version.release,
        androidSdk: a.version.sdkInt,
        isPhysicalDevice: a.isPhysicalDevice,
      );
    }
    if (Platform.isIOS) {
      final i = await plugin.iosInfo;
      return DeviceValidationMetadata(
        platform: 'ios',
        iosModel: i.utsname.machine,
        iosVersion: i.systemVersion,
        isPhysicalDevice: i.isPhysicalDevice,
      );
    }
    return DeviceValidationMetadata(platform: Platform.operatingSystem);
  }

  Map<String, dynamic> toJson() => {
        'platform': platform,
        if (androidModel != null) 'androidModel': androidModel,
        if (androidVersion != null) 'androidVersion': androidVersion,
        if (androidSdk != null) 'androidSdk': androidSdk,
        if (iosModel != null) 'iosModel': iosModel,
        if (iosVersion != null) 'iosVersion': iosVersion,
        if (isPhysicalDevice != null) 'isPhysicalDevice': isPhysicalDevice,
      };
}