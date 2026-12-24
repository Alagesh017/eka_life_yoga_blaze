import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';

/// Legacy [CameraView._buildWiFiIndicator] — connectivity + coarse latency check.
class YogaConnectivityIndicator extends StatefulWidget {
  const YogaConnectivityIndicator({super.key});

  @override
  State<YogaConnectivityIndicator> createState() =>
      _YogaConnectivityIndicatorState();
}

class _YogaConnectivityIndicatorState extends State<YogaConnectivityIndicator> {
  ConnectivityResult _connectivity = ConnectivityResult.none;
  bool _isFast = true;
  StreamSubscription<ConnectivityResult>? _sub;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    _sub = Connectivity().onConnectivityChanged.listen((r) {
      if (!mounted) return;
      setState(() => _connectivity = r);
      unawaited(_probeSpeed());
    });
  }

  Future<void> _refresh() async {
    final r = await Connectivity().checkConnectivity();
    if (!mounted) return;
    setState(() => _connectivity = r);
    await _probeSpeed();
  }

  Future<void> _probeSpeed() async {
    try {
      final sw = Stopwatch()..start();
      await Dio().get(
        'https://www.google.com',
        options: Options(sendTimeout: const Duration(milliseconds: 3000)),
      );
      sw.stop();
      if (!mounted) return;
      setState(() => _isFast = sw.elapsedMilliseconds < 200);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isFast = false);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    IconData icon = Icons.wifi_off;
    Color color = AppColors.red;

    if (_connectivity == ConnectivityResult.mobile ||
        _connectivity == ConnectivityResult.wifi) {
      icon = _isFast ? Icons.wifi : Icons.wifi_rounded;
      color = _isFast ? AppColors.orange : AppColors.green;
    }

    return Positioned(
      top: 250,
      left: 10,
      child: Icon(icon, color: color, size: 26),
    );
  }
}
