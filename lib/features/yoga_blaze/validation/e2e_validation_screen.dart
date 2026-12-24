import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga_practice/pose/pose_landmarker_service.dart';
import '../debug/landmark/landmark_benchmark_eval_mode.dart';
import '../debug/landmark/landmark_benchmark_runner.dart';
import '../debug/landmark/landmark_recording_models.dart';
import 'device_validation_metadata.dart';
import 'e2e_validation_profile.dart';
import 'feature_production_verdict.dart';
import 'pipeline_latency_snapshot.dart';
import 'regression_manual_checklist.dart';

/// Phase 16 device validation hub (debug).
class E2eValidationScreen extends StatefulWidget {
  const E2eValidationScreen({super.key, this.initialRecording});

  /// Optional recording loaded on [YogaLandmarkBenchmarkScreen] for replay metrics.
  final LandmarkRecording? initialRecording;

  @override
  State<E2eValidationScreen> createState() => _E2eValidationScreenState();
}

class _E2eValidationScreenState extends State<E2eValidationScreen> {
  E2eValidationProfile _selected = E2eValidationProfile.aLegacyJpegRaw;
  DeviceValidationMetadata? _device;
  PipelineLatencySnapshot? _latency;
  LandmarkRecording? _recording;
  Map<String, dynamic>? _replaySummary;
  String? _message;

  @override
  void initState() {
    super.initState();
    _recording = widget.initialRecording;
    if (kDebugMode) {
      unawaited(_loadDevice());
      unawaited(_detectProfile());
      if (widget.initialRecording != null) {
        _runReplay(widget.initialRecording);
      }
    }
  }

  Future<void> _loadDevice() async {
    final d = await DeviceValidationMetadata.capture();
    if (mounted) setState(() => _device = d);
  }

  Future<void> _detectProfile() async {
    final p = await E2eValidationProfileApplier.detectActive();
    if (p != null && mounted) setState(() => _selected = p);
  }

  Future<void> _applyProfile() async {
    await E2eValidationProfileApplier.apply(_selected);
    setState(() {
      _message =
          'Profile ${_selected.id} saved. Fully quit and reopen practice screen.';
    });
  }

  Future<void> _captureLatency() async {
    final mp = PoseLandmarkerService();
    final yuv = await mp.readYuvPipelineStats();
    final snap = PipelineLatencySnapshot.capture(nativeYuvStats: yuv);
    setState(() {
      _latency = snap;
      _message = 'Latency snapshot captured (partial stages — see JSON).';
    });
  }

  void _runReplay(LandmarkRecording? rec) {
    if (rec == null) {
      setState(() => _message = 'Load a recording on Landmark A/B screen first.');
      return;
    }
    final reports = const LandmarkBenchmarkRunner().runAll(rec);
    final raw = reports[LandmarkBenchmarkEvalMode.raw]!;
    final euro = reports[LandmarkBenchmarkEvalMode.oneEuro]!;
    setState(() {
      _recording = rec;
      _replaySummary = {
        'recording': rec.name,
        'isSynthetic': rec.isSynthetic,
        'rawRmsDisp': raw.rmsLandmarkDisplacement,
        'oneEuroRmsDisp': euro.rmsLandmarkDisplacement,
        'rawWristJitter': raw.jitterWrists,
        'oneEuroWristJitter': euro.jitterWrists,
        'rawEvalP95Us': raw.evalLatencyP95Us,
        'oneEuroEvalP95Us': euro.evalLatencyP95Us,
        'rawRespFrames': raw.avgResponseFrames,
        'oneEuroRespFrames': euro.avgResponseFrames,
        'note': 'Replay cannot validate YUV or low-light — device only.',
      };
    });
  }

  Future<void> _copyReport() async {
    final payload = {
      'phase': 16,
      'profile': _selected.id,
      'device': _device?.toJson(),
      'latency': _latency?.toJson(),
      'replay': _replaySummary,
      'verdicts': Phase16FeatureVerdicts.defaults
          .map(
            (v) => {
              'feature': v.featureName,
              'verdict': v.verdict.name,
              'rationale': v.rationale,
            },
          )
          .toList(),
      'automatedTests': 'flutter test + :app:testDebugUnitTest',
      'deviceMeasurementsPending': true,
    };
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(payload)),
    );
    setState(() => _message = 'Report JSON copied to clipboard.');
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        body: Center(child: Text('E2E validation requires a debug build.')),
      );
    }

    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.deepIndigo,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('E2E Validation (Phase 16)'),
          backgroundColor: const Color(0xFF070D28),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Production default: Profile A. Change one profile per recording.',
              style: TextStyle(color: AppColors.softLavender),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<E2eValidationProfile>(
              value: _selected,
              decoration: const InputDecoration(labelText: 'Validation profile'),
              items: E2eValidationProfile.values
                  .map(
                    (p) => DropdownMenuItem(value: p, child: Text(p.label)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selected = v ?? _selected),
            ),
            ElevatedButton(
              onPressed: () => unawaited(_applyProfile()),
              child: const Text('Apply profile (prefs)'),
            ),
            const Divider(height: 32),
            Text('Device: ${_device?.toJson() ?? 'loading…'}'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => unawaited(_captureLatency()),
              child: const Text('Capture pipeline latency snapshot'),
            ),
            if (_latency != null)
              SelectableText(_latency!.toJson().toString()),
            const Divider(height: 32),
            ElevatedButton(
              onPressed: () => _runReplay(_recording),
              child: const Text('Run replay eval comparison (needs recording)'),
            ),
            if (_replaySummary != null)
              SelectableText(_replaySummary.toString()),
            const Divider(height: 32),
            const Text('Manual regression checklist',
                style: TextStyle(fontWeight: FontWeight.bold)),
            ...RegressionManualChecklist.items.map((e) => ListTile(
                  dense: true,
                  title: Text(e, style: const TextStyle(fontSize: 13)),
                )),
            const Divider(height: 32),
            const Text('Feature verdicts (pre-device)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            ...Phase16FeatureVerdicts.defaults.map(
              (v) => ListTile(
                dense: true,
                title: Text(v.featureName, style: const TextStyle(fontSize: 12)),
                subtitle: Text('${v.verdict.name}: ${v.rationale}',
                    style: const TextStyle(fontSize: 11)),
              ),
            ),
            ElevatedButton(
              onPressed: () => unawaited(_copyReport()),
              child: const Text('Copy validation report JSON'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: const TextStyle(color: Colors.amber)),
            ],
          ],
        ),
      ),
    );
  }
}