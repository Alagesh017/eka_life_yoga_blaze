import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../yoga_blaze/settings/yoga_camera_preference.dart';
import '../../../yoga_blaze/view/yoga_blaze_practice_screen.dart';
import '../../voice/yoga_practice_audio.dart';
import '../services/yoga_camera_launcher.dart';
import 'phone_placement_reference_video.dart';
import 'phone_placement_sensor_controller.dart';
import 'phone_placement_tilt_lines.dart';

/// Pre-camera floor placement — video guide + tilt lines, then yoga camera.
class PhonePlacementScreen extends StatefulWidget {
  const PhonePlacementScreen({
    super.key,
    required this.args,
    required this.yogaCodeId,
    required this.sessionKey,
  });

  final YogaExerciseLaunchArgs args;
  final int yogaCodeId;
  final String sessionKey;

  @override
  State<PhonePlacementScreen> createState() => _PhonePlacementScreenState();
}

class _PhonePlacementScreenState extends State<PhonePlacementScreen> {
  final _sensors = PhonePlacementSensorController();
  final _countdown = ValueNotifier<int?>(null);
  final _audio = YogaPracticeAudio();
  Timer? _tick;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _sensors.addListener(_onSensorTick);
    _sensors.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onSecondTick());
    unawaited(_audio.playPlacementGuide());
  }

  void _onSensorTick() {
    if (_navigating) return;
    if (!_sensors.isCorrectlyPlaced) {
      if (_countdown.value != null) _countdown.value = null;
      return;
    }
    if (_countdown.value == null) _countdown.value = 3;
  }

  void _onSecondTick() {
    if (_navigating || _countdown.value == null) return;
    if (!_sensors.isCorrectlyPlaced) {
      _countdown.value = null;
      return;
    }
    if (_countdown.value! <= 1) {
      unawaited(_openCamera(useFrontCamera: true));
      return;
    }
    _countdown.value = _countdown.value! - 1;
  }

  Future<void> _openCamera({required bool useFrontCamera}) async {
    if (_navigating || !mounted) return;
    _navigating = true;
    await YogaCameraPreference.saveUseFrontCamera(useFrontCamera);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => YogaBlazePracticeScreen.fromLaunchArgs(
          widget.args,
          yogaCodeId: widget.yogaCodeId,
          useFrontCamera: useFrontCamera,
          key: ValueKey('${widget.sessionKey}-cam'),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    _countdown.dispose();
    _sensors
      ..removeListener(_onSensorTick)
      ..dispose();
    unawaited(_audio.dispose());
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Colors.black : Colors.white;
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 7,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PhonePlacementReferenceVideo(
                  key: const ValueKey('placement_video_pane'),
                  blendColor: bg,
                ),
                Positioned(
                  top: topPad,
                  left: 4,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.25),
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      tooltip: 'Back',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: _PlacementBottomPanel(
              sensors: _sensors,
              countdown: _countdown,
              isDark: isDark,
              onRearCamera: () => _openCamera(useFrontCamera: false),
              onContinueFront: () => _openCamera(useFrontCamera: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlacementBottomPanel extends StatelessWidget {
  const _PlacementBottomPanel({
    required this.sensors,
    required this.countdown,
    required this.isDark,
    required this.onRearCamera,
    required this.onContinueFront,
  });

  final PhonePlacementSensorController sensors;
  final ValueNotifier<int?> countdown;
  final bool isDark;
  final VoidCallback onRearCamera;
  final VoidCallback onContinueFront;

  @override
  Widget build(BuildContext context) {
    final muted = isDark ? Colors.white70 : const Color(0xFF6B7C8F);
    final brightness = Theme.of(context).brightness;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: ListenableBuilder(
          listenable: sensors,
          builder: (context, _) {
            final aligned = sensors.isInTargetBand && !sensors.isMoving;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: PhonePlacementTiltLines(
                    barPosition: sensors.tiltVisualPosition,
                    isAligned: aligned,
                    brightness: brightness,
                  ),
                ),
                ValueListenableBuilder<int?>(
                  valueListenable: countdown,
                  builder: (context, value, _) {
                    if (value != null) {
                      return Text(
                        '$value',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF5EE87A),
                          height: 1,
                        ),
                      );
                    }
                    return Text(
                      sensors.subInstruction,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: muted,
                        height: 1.3,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _RearCameraButton(
                  isDark: isDark,
                  onPressed: onRearCamera,
                ),
                if (!sensors.sensorsAvailable) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onContinueFront,
                    child: const Text('Continue with front camera'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RearCameraButton extends StatelessWidget {
  const _RearCameraButton({
    required this.isDark,
    required this.onPressed,
  });

  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final border = isDark
        ? AppColors.white.withValues(alpha: 0.28)
        : AppColors.deepIndigo.withValues(alpha: 0.22);
    final fg = isDark ? AppColors.white : AppColors.deepIndigo;

    return SizedBox(
      height: 48,
      child: Material(
        color: isDark
            ? AppColors.white.withValues(alpha: 0.06)
            : AppColors.softLavender.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.flip_camera_ios_rounded,
                  color: AppColors.tealCyan, size: 22),
              const SizedBox(width: 10),
              Text(
                'Use rear camera',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}