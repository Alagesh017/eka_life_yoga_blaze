// ignore_for_file: library_private_types_in_public_api

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../app/common/widgets_lib/shared_widgets/feature_safe_body.dart';
import '../../../widgets/custom_appbar.dart';
import '../face_presence/meditation_face_presence_monitor.dart';
import '../../home_screen/service/meditation_service.dart';

class BreathPhase {
  final String label;
  final int seconds;
  final String imagePath;
  final Color color;
  final String description;
  final bool? expand;

  const BreathPhase({
    required this.label,
    required this.seconds,
    required this.imagePath,
    required this.color,
    required this.description,
    this.expand,
  });
}

class BreathingConfig {
  final String title;
  final String subtitle;
  final String benefits;
  final List<String> instructions;
  final List<BreathPhase> phases;

  const BreathingConfig({
    required this.title,
    required this.subtitle,
    required this.benefits,
    required this.instructions,
    required this.phases,
  });
}

class GenericBreathingScreen extends StatelessWidget {
  GenericBreathingScreen({super.key, required this.config});

  final BreathingConfig config;

  late final String _tag = 'generic-breathing-${config.title.hashCode}';
  late final _GenericBreathingController c =
      Get.put(_GenericBreathingController(config), tag: _tag, permanent: false);

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await c.stopSession();
          if (context.mounted) Navigator.of(context).pop();
        },
        child: Scaffold(
          backgroundColor: HomeScreenTheme.breathingPageBackground(context),
          appBar: CustomAppBar(
            title: config.title,
            showBackButton: true,
            showMenu: false,
            showHomeButton: false,
            onBackPressed: () async {
              await c.stopSession();
              if (context.mounted) Navigator.pop(context);
            },
          ),
          body: FeatureSafeBody(
            child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (c.isRunning.value) ...[
                  _buildSessionTimerChip(context),
                  const SizedBox(height: 8),
                  _buildFacePresenceBanner(context),
                ] else
                  _buildInstructionCard(context),
                const SizedBox(height: 10),
                Expanded(child: _buildBreathingVisual(context)),
                const SizedBox(height: 10),
                _buildPhaseLabel(context),
                const SizedBox(height: 6),
                _buildPhaseProgressBar(),
                const SizedBox(height: 10),
                _buildStats(context),
                const SizedBox(height: 14),
                _buildStartButton(),
                const SizedBox(height: 10),
                _buildBenefitCard(context),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildFacePresenceBanner(BuildContext context) {
    final presence = c.facePresence.value;
    final paused = c.isPausedForFace.value;

    late final Color bg;
    late final Color border;
    late final Color fg;
    late final IconData icon;
    late final String title;
    late final String subtitle;

    switch (presence) {
      case MeditationFacePresence.initializing:
        bg = AppColors.teal50;
        border = AppColors.teal200;
        fg = AppColors.teal900;
        icon = Icons.accessibility_new_outlined;
        title = 'Waiting for you';
        subtitle = 'Stand in front of the camera to begin';
        break;
      case MeditationFacePresence.present:
        bg = AppColors.teal50;
        border = AppColors.teal200;
        fg = AppColors.teal900;
        icon = Icons.accessibility_new;
        title = 'You\'re in frame';
        subtitle = paused ? 'Resuming session…' : 'Meditation in progress';
        break;
      case MeditationFacePresence.absent:
        bg = AppColors.red50;
        border = AppColors.red300;
        fg = AppColors.red600;
        icon = Icons.person_off_outlined;
        title = 'Paused — stepped away';
        subtitle = 'Return in front of the camera to continue';
        break;
      case MeditationFacePresence.noCameraPermission:
        bg = AppColors.teal50;
        border = AppColors.amberAccent;
        fg = AppColors.teal900;
        icon = Icons.no_photography_outlined;
        title = 'Camera permission needed';
        subtitle = 'Allow camera to auto-pause when you leave frame';
        break;
      case MeditationFacePresence.cameraUnavailable:
        bg = HomeScreenTheme.accentSurface(context);
        border = HomeScreenTheme.border(context);
        fg = HomeScreenTheme.mutedText(context);
        icon = Icons.videocam_off_outlined;
        title = 'Camera unavailable';
        subtitle = 'Session runs without presence detection';
        break;
      case MeditationFacePresence.idle:
        bg = HomeScreenTheme.accentSurface(context);
        border = HomeScreenTheme.border(context);
        fg = HomeScreenTheme.mutedText(context);
        icon = Icons.person_outline;
        title = 'Presence check';
        subtitle = '';
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: fg.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionTimerChip(BuildContext context) {
    final accent = HomeScreenTheme.detailPrimary(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 15, color: accent),
          const SizedBox(width: 6),
          Text(
            c.sessionTime,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal300.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.darkTeal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.info_outline_rounded,
                    size: 18, color: AppColors.darkTeal),
              ),
              const SizedBox(width: 8),
              Text(
                'How to do it',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(
            config.instructions.length,
            (i) => _step(context, '${i + 1}', config.instructions[i]),
          ),
        ],
      ),
    );
  }

  Widget _step(BuildContext context, String num, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.darkTeal,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                num,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: HomeScreenTheme.bodyText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreathingVisual(BuildContext context) {
    final phase = c.isRunning.value ? c.currentPhase : c.phases.first;
    final targetScale = !c.isRunning.value
        ? 1.0
        : phase.expand == true
            ? 1.0
            : phase.expand == false
                ? 0.85
                : 0.92;

    return Container(
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: phase.color.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            height: 5,
            color: phase.color,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      duration: Duration(seconds: c.currentPhase.seconds),
                      tween: Tween<double>(begin: 0.85, end: targetScale),
                      curve: Curves.easeInOut,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        transitionBuilder: (child, anim) =>
                            FadeTransition(opacity: anim, child: child),
                        child: Image.asset(
                          phase.imagePath,
                          key: ValueKey(phase.imagePath),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                    decoration: BoxDecoration(
                      color: phase.color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      c.isRunning.value ? phase.label : 'Ready',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: phase.color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseLabel(BuildContext context) {
    if (!c.isRunning.value) {
      return Text(
        'Press Start to begin your session',
        style: GoogleFonts.poppins(
          fontSize: 13,
          color: HomeScreenTheme.mutedText(context),
        ),
        textAlign: TextAlign.center,
      );
    }
    final phase = c.currentPhase;
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            '${c.countdown.value}',
            key: ValueKey(c.countdown.value),
            style: GoogleFonts.poppins(
              fontSize: 52,
              fontWeight: FontWeight.w800,
              color: phase.color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          phase.description,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            color: HomeScreenTheme.mutedText(context),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildPhaseProgressBar() {
    final currentPhaseIdx = c.phaseIdx.value % c.phases.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(c.phases.length, (i) {
        final active = c.isRunning.value && currentPhaseIdx == i;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 32 : 10,
          height: 6,
          decoration: BoxDecoration(
            color: active
                ? c.phases[i].color
                : c.phases[i].color.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }

  Widget _buildStats(BuildContext context) {
    final totalSecs = c.totalCycleSeconds;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _statBadge(context, Icons.loop_rounded, '${c.cycles.value}', 'Cycles'),
        const SizedBox(width: 28),
        _statBadge(
          context,
          Icons.category_rounded,
          '${c.phases.length}',
          'Phases',
        ),
        const SizedBox(width: 28),
        _statBadge(
          context,
          Icons.timer_rounded,
          '${totalSecs}s',
          'Per cycle',
        ),
      ],
    );
  }

  Widget _statBadge(
    BuildContext context,
    IconData icon,
    String value,
    String label,
  ) {
    return Column(
      children: [
        Icon(icon, size: 18, color: HomeScreenTheme.subtleText(context)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: HomeScreenTheme.bodyText(context),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: HomeScreenTheme.subtleText(context),
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton() {
    final running = c.isRunning.value;
    return GestureDetector(
      onTap: running ? c.stopSession : c.startSession,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 180,
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          gradient: LinearGradient(
            colors: running
                ? [AppColors.redAccent, AppColors.red600]
                : [AppColors.teal700, AppColors.darkTeal],
          ),
          boxShadow: [
            BoxShadow(
              color: (running ? AppColors.redAccent : AppColors.teal700)
                  .withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: AppColors.white,
                size: 26,
              ),
              const SizedBox(width: 8),
              Text(
                running ? 'Stop' : 'Start',
                style: GoogleFonts.poppins(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: HomeScreenTheme.brandGradient(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.tealStart.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.favorite_rounded,
              color: AppColors.red300, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Helps with',
                  style: GoogleFonts.poppins(
                    color: AppColors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  config.benefits,
                  style: GoogleFonts.poppins(
                    color: AppColors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GenericBreathingController extends GetxController {
  _GenericBreathingController(this.config);
  final BreathingConfig config;

  final RxInt phaseIdx = 0.obs;
  final RxInt countdown = 0.obs;
  final RxBool isRunning = false.obs;
  final RxBool isPausedForFace = false.obs;
  final Rx<MeditationFacePresence> facePresence =
      MeditationFacePresence.idle.obs;
  final RxInt cycles = 0.obs;
  final RxInt sessionSecs = 0.obs;

  MeditationFacePresenceMonitor? _faceMonitor;

  Timer? _phaseTimer;
  Timer? _sessionTimer;
  AudioPlayer? _bgPlayer;
  AudioPlayer? _inhalePlayer;
  AudioPlayer? _exhalePlayer;
  AudioPlayer? _holdPlayer;
  AudioPlayer? _cuePlayer;
  bool _finalizingSession = false;
  bool _backendSessionStarted = false;

  List<BreathPhase> get phases => config.phases;
  BreathPhase get currentPhase => phases[phaseIdx.value % phases.length];
  int get totalCycleSeconds => phases.fold(0, (s, p) => s + p.seconds);

  String get sessionTime {
    final m = sessionSecs.value ~/ 60;
    final s = sessionSecs.value % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void onInit() {
    super.onInit();
    countdown.value = phases.first.seconds;
    _initAudio();
  }

  Future<void> _initAudio() async {
    try {
      _bgPlayer = AudioPlayer();
      await _bgPlayer!.setAsset('assets/audio/Quartz_Tide.mp3');
      await _bgPlayer!.setVolume(0.20);
      await _bgPlayer!.setLoopMode(LoopMode.one);
    } catch (_) {}
    try {
      _cuePlayer = AudioPlayer();
      await _cuePlayer!.setAsset('assets/audio/CameraView.mp3');
      await _cuePlayer!.setVolume(0.5);
    } catch (_) {}
    try {
      _inhalePlayer = AudioPlayer();
      await _inhalePlayer!.setAsset('assets/audio/inhale.mp3');
      await _inhalePlayer!.setVolume(0.7);
    } catch (_) {}
    try {
      _exhalePlayer = AudioPlayer();
      await _exhalePlayer!.setAsset('assets/audio/enhale.mp3');
      await _exhalePlayer!.setVolume(0.7);
    } catch (_) {}
    try {
      _holdPlayer = AudioPlayer();
      await _holdPlayer!.setAsset('assets/audio/hold.mp3');
      await _holdPlayer!.setVolume(0.7);
    } catch (_) {}
  }

  void _playCue(BreathPhase phase) {
    final label = phase.label.toLowerCase();
    final isInhale = label.contains('inhale') || label.contains('left');
    final isExhale = label.contains('exhale') ||
        label.contains('right') ||
        label.contains('hum') ||
        label.contains('ha');
    final isHold = label.contains('hold') || label.contains('retain');

    if (isInhale && _inhalePlayer != null) {
      _inhalePlayer!.seek(Duration.zero);
      _inhalePlayer!.play();
    } else if (isExhale && _exhalePlayer != null) {
      _exhalePlayer!.seek(Duration.zero);
      _exhalePlayer!.play();
    } else if (isHold && _holdPlayer != null) {
      _holdPlayer!.seek(Duration.zero);
      _holdPlayer!.play();
    } else {
      _cuePlayer?.seek(Duration.zero);
      _cuePlayer?.play();
    }
  }

  Future<void> startSession() async {
    await WakelockPlus.enable();
    isRunning.value = true;
    isPausedForFace.value = true;
    facePresence.value = MeditationFacePresence.initializing;
    phaseIdx.value = 0;
    countdown.value = phases.first.seconds;
    cycles.value = 0;
    sessionSecs.value = 0;

    _backendSessionStarted = false;

    await _faceMonitor?.stop();
    final monitor = MeditationFacePresenceMonitor(
      onPresenceChanged: _onFacePresenceChanged,
    );
    _faceMonitor = monitor;

    try {
      await monitor.start();
    } catch (_) {
      if (_faceMonitor == monitor) {
        facePresence.value = MeditationFacePresence.cameraUnavailable;
      }
    }

    // User may have left the screen while the camera was starting.
    if (!isRunning.value || _faceMonitor != monitor) {
      await monitor.stop();
      return;
    }

    facePresence.value = monitor.presence;

    if (_shouldPauseForPresence(facePresence.value)) {
      _pauseForFace(keepRunningState: true);
    } else {
      _resumeFromFace();
    }
  }

  bool _shouldPauseForPresence(MeditationFacePresence presence) {
    return presence == MeditationFacePresence.absent ||
        presence == MeditationFacePresence.initializing;
  }

  void _onFacePresenceChanged(MeditationFacePresence presence) {
    facePresence.value = presence;
    if (!isRunning.value) return;

    if (presence == MeditationFacePresence.present) {
      _resumeFromFace();
    } else if (_shouldPauseForPresence(presence)) {
      _pauseForFace(keepRunningState: true);
    }
  }

  void _pauseForFace({bool keepRunningState = false}) {
    if (!keepRunningState && !isRunning.value) return;
    if (isPausedForFace.value) return;
    isPausedForFace.value = true;
    _phaseTimer?.cancel();
    _phaseTimer = null;
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _bgPlayer?.pause();
    _inhalePlayer?.stop();
    _exhalePlayer?.stop();
    _holdPlayer?.stop();
    _cuePlayer?.stop();
  }

  Future<void> _startBackendSessionIfNeeded() async {
    if (_backendSessionStarted) return;
    _backendSessionStarted = true;
    await MeditationService.startSession(
      meditationType: config.subtitle,
      meditationTitle: config.title,
      sessionData: {
        'phases': config.phases.map((p) => p.label).toList(),
        'benefits': config.benefits,
      },
    );
  }

  void _resumeFromFace() {
    if (!isRunning.value || !isPausedForFace.value) return;
    if (_shouldPauseForPresence(facePresence.value)) return;

    unawaited(_startBackendSessionIfNeeded());
    isPausedForFace.value = false;
    _bgPlayer?.play();
    _playCue(currentPhase);
    _startPhaseCountdown();
    _startSessionTimer();
  }

  Future<void> stopSession() async {
    if (_finalizingSession) return;
    _finalizingSession = true;
    final wasRunning = isRunning.value;
    isRunning.value = false;
    final monitor = _faceMonitor;
    _faceMonitor = null;

    _phaseTimer?.cancel();
    _phaseTimer = null;
    _sessionTimer?.cancel();
    _sessionTimer = null;
    isPausedForFace.value = false;
    if (monitor != null) {
      await monitor.stop();
    }
    facePresence.value = MeditationFacePresence.idle;
    _bgPlayer?.stop();
    _inhalePlayer?.stop();
    _exhalePlayer?.stop();
    _holdPlayer?.stop();
    _cuePlayer?.stop();

    try {
      if (wasRunning && _backendSessionStarted) {
        await MeditationService.updateCurrentSession(
            completedCycles: cycles.value);
        await MeditationService.completeSession();
      }
      _backendSessionStarted = false;
    } finally {
      await WakelockPlus.disable();
      _finalizingSession = false;
    }
  }

  void _startPhaseCountdown() {
    _phaseTimer?.cancel();
    countdown.value = currentPhase.seconds;
    _phaseTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!isRunning.value || isPausedForFace.value) {
        if (!isRunning.value) t.cancel();
        return;
      }
      if (countdown.value > 1) {
        countdown.value--;
      } else {
        t.cancel();
        _nextPhase();
      }
    });
  }

  void _nextPhase() {
    if (!isRunning.value || isPausedForFace.value) return;
    final wasLast = (phaseIdx.value % phases.length) == (phases.length - 1);
    phaseIdx.value++;
    if (wasLast) cycles.value++;
    countdown.value = currentPhase.seconds;
    HapticFeedback.lightImpact();
    _playCue(currentPhase);
    _startPhaseCountdown();
  }

  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!isRunning.value || isPausedForFace.value) {
        if (!isRunning.value) t.cancel();
        return;
      }
      sessionSecs.value++;
    });
  }

  @override
  void onClose() {
    unawaited(WakelockPlus.disable());
    if (isRunning.value && !_finalizingSession && _backendSessionStarted) {
      final completedCycles = cycles.value;
      isRunning.value = false;
      unawaited(MeditationService.updateCurrentSession(
        completedCycles: completedCycles,
      ).then((_) => MeditationService.completeSession()));
    }
    _backendSessionStarted = false;
    _phaseTimer?.cancel();
    _sessionTimer?.cancel();
    unawaited(_faceMonitor?.stop());
    _faceMonitor = null;
    _bgPlayer?.stop();
    _cuePlayer?.stop();
    _inhalePlayer?.stop();
    _exhalePlayer?.stop();
    _holdPlayer?.stop();
    _bgPlayer?.dispose();
    _cuePlayer?.dispose();
    _inhalePlayer?.dispose();
    _exhalePlayer?.dispose();
    _holdPlayer?.dispose();
    super.onClose();
  }
}
