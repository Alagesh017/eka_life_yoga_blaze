import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../coordinate/coordinate_debug_flags.dart';
import '../../low_light/low_light_inference_config.dart';
import '../../low_light/low_light_measurement_scenarios.dart';
import '../../camera/native/yuv_pipeline_config.dart';
import 'landmark_benchmark_eval_mode.dart';
import 'landmark_benchmark_metrics.dart';
import 'landmark_benchmark_runner.dart';
import 'landmark_recording_models.dart';
import 'landmark_stream_recorder.dart';
import 'synthetic_landmark_sequences.dart';
import '../../validation/e2e_validation_screen.dart';
import '../overlay/overlay_landmark_debug_panel.dart';

/// Debug-only landmark A/B benchmark and recording controls.
class YogaLandmarkBenchmarkScreen extends StatefulWidget {
  const YogaLandmarkBenchmarkScreen({super.key});

  @override
  State<YogaLandmarkBenchmarkScreen> createState() =>
      _YogaLandmarkBenchmarkScreenState();
}

class _YogaLandmarkBenchmarkScreenState
    extends State<YogaLandmarkBenchmarkScreen> {
  final _runner = const LandmarkBenchmarkRunner();
  List<File> _files = [];
  LandmarkRecording? _recording;
  Map<LandmarkBenchmarkEvalMode, LandmarkBenchmarkReport>? _reports;
  LandmarkBenchmarkEvalMode _selectedMode = LandmarkBenchmarkEvalMode.raw;
  bool _busy = false;
  String? _message;
  bool _coordinateGrid = CoordinateDebugFlags.enabled;
  LowLightMeasurementScenario? _lightingScenario;
  LowLightInferenceMode _lowLightMode =
      LowLightInferenceConfig.load().mode;
  YuvPipelineMode _yuvMode = YuvPipelineConfig.load();

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      unawaited(_refreshFiles());
    }
  }

  Future<void> _refreshFiles() async {
    final files = await LandmarkStreamRecorder.listRecordingFiles();
    if (!mounted) return;
    setState(() => _files = files);
  }

  Future<void> _loadFile(File file) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final rec = await LandmarkRecording.loadJsonlFile(file);
      setState(() => _recording = rec);
    } catch (e) {
      setState(() => _message = 'Load failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runBenchmark() async {
    final rec = _recording;
    if (rec == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    await Future<void>.delayed(Duration.zero);
    try {
      final reports = _runner.runAll(rec);
      setState(() => _reports = reports);
    } catch (e) {
      setState(() => _message = 'Benchmark failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _loadSynthetic(String name) {
    final match = SyntheticLandmarkSequences.catalog()
        .where((r) => r.name == name)
        .toList();
    if (match.isEmpty) return;
    setState(() {
      _recording = match.first;
      _reports = null;
      _message = 'Loaded synthetic sequence (not device data).';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        body: Center(child: Text('Benchmark available in debug builds only.')),
      );
    }

    final recorder = LandmarkStreamRecorder.instance;
    final selectedReport = _reports?[_selectedMode];

    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.deepIndigo,
        cardColor: const Color(0xFF121A45),
        colorScheme: const ColorScheme.dark(
          primary: AppColors.tealCyan,
          secondary: AppColors.lavenderPurple,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Landmark A/B Benchmark'),
          backgroundColor: const Color(0xFF070D28),
          actions: [
            IconButton(
              tooltip: 'Phase 16 E2E validation',
              icon: const Icon(Icons.fact_check_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => E2eValidationScreen(
                      initialRecording: _recording,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const OverlayLandmarkDebugPanel(),
                  const SizedBox(height: 12),
                  const Text(
                    'Reopen the practice screen after changing overlay mode.',
                    style: TextStyle(fontSize: 11, color: Colors.amber),
                  ),
                  const SizedBox(height: 16),
                  _sectionTitle('Recording (pre-eval landmarks)'),
                  Text(
                    recorder.isRecording
                        ? 'Active: ${recorder.sessionName} · ${recorder.writtenFrames} frames'
                        : 'Idle — production eval remains RAW',
                    style: const TextStyle(color: AppColors.softLavender),
                  ),
                  if (recorder.droppedPendingLines > 0)
                    Text(
                      'Dropped pending lines (backpressure): '
                      '${recorder.droppedPendingLines}',
                      style: const TextStyle(color: Colors.amber),
                    ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<LowLightMeasurementScenario?>(
                    decoration: const InputDecoration(
                      labelText: 'Lighting scenario (device tag)',
                    ),
                    value: _lightingScenario,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Unset')),
                      ...LowLightMeasurementScenario.values.map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.label),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _lightingScenario = v),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<LowLightInferenceMode>(
                    decoration: const InputDecoration(
                      labelText: 'Inference preprocess (experimental)',
                    ),
                    value: _lowLightMode,
                    items: LowLightInferenceMode.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m.name),
                          ),
                        )
                        .toList(),
                    onChanged: (m) async {
                      if (m == null) return;
                      await LowLightInferenceConfig.saveMode(m);
                      setState(() => _lowLightMode = m);
                    },
                  ),
                  const Text(
                    'Reopen practice screen after changing preprocess mode. '
                    'Default OFF for production.',
                    style: TextStyle(fontSize: 11, color: Colors.amber),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<YuvPipelineMode>(
                    decoration: const InputDecoration(
                      labelText: 'Android YUV pipeline (experimental)',
                    ),
                    value: _yuvMode,
                    items: YuvPipelineMode.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m.name),
                          ),
                        )
                        .toList(),
                    onChanged: (m) async {
                      if (m == null) return;
                      await YuvPipelineConfig.saveMode(m);
                      setState(() => _yuvMode = m);
                    },
                  ),
                  const Text(
                    'legacyJpeg = production default. directInference removes '
                    'JPEG but needs device validation.',
                    style: TextStyle(fontSize: 11, color: Colors.amber),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: recorder.isRecording
                            ? null
                            : () async {
                                LandmarkStreamRecorder.instance
                                    .setLightingScenario(
                                  _lightingScenario?.storageKey,
                                );
                                await recorder.startSession('practice');
                                setState(() {});
                              },
                        child: const Text('Start recording'),
                      ),
                      ElevatedButton(
                        onPressed: recorder.isRecording
                            ? () async {
                                await recorder.stopSession();
                                await _refreshFiles();
                                setState(() {});
                              }
                            : null,
                        child: const Text('Stop & export'),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _sectionTitle('Coordinate alignment (device)'),
                  SwitchListTile(
                    title: const Text('Preview alignment grid'),
                    subtitle: const Text(
                      'Debug overlay on practice camera — '
                      'validate on a physical device.',
                    ),
                    value: _coordinateGrid,
                    onChanged: (v) async {
                      await CoordinateDebugFlags.setEnabled(v);
                      setState(() => _coordinateGrid = v);
                    },
                  ),
                  const Divider(height: 32),
                  _sectionTitle('Replay source'),
                  Text(
                    _recording == null
                        ? 'No recording selected'
                        : '${_recording!.name} · ${_recording!.totalFrames} frames'
                            '${_recording!.isSynthetic ? ' (SYNTHETIC)' : ''}',
                  ),
                  const SizedBox(height: 8),
                  ..._files.take(8).map(
                        (f) => ListTile(
                          dense: true,
                          title: Text(
                            f.uri.pathSegments.last,
                            style: const TextStyle(fontSize: 13),
                          ),
                          onTap: () => unawaited(_loadFile(f)),
                        ),
                      ),
                  const SizedBox(height: 8),
                  Text(
                    'Synthetic test sequences',
                    style: TextStyle(
                      color: AppColors.softLavender.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: SyntheticLandmarkSequences.catalog()
                        .map(
                          (s) => ActionChip(
                            label: Text(
                              s.name.replaceFirst('synthetic_', ''),
                              style: const TextStyle(fontSize: 11),
                            ),
                            onPressed: () => _loadSynthetic(s.name),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _recording == null ? null : _runBenchmark,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Run A/B replay benchmark'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, style: const TextStyle(color: Colors.amber)),
                  ],
                  if (_reports != null) ...[
                    const Divider(height: 32),
                    _sectionTitle('Mode detail'),
                    SegmentedButton<LandmarkBenchmarkEvalMode>(
                      segments: LandmarkBenchmarkEvalMode.values
                          .map(
                            (m) => ButtonSegment(
                              value: m,
                              label: Text(
                                m.label,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          )
                          .toList(),
                      selected: {_selectedMode},
                      onSelectionChanged: (s) =>
                          setState(() => _selectedMode = s.first),
                    ),
                    const SizedBox(height: 16),
                    if (selectedReport != null) _detailCard(selectedReport),
                    const SizedBox(height: 16),
                    _sectionTitle('Side-by-side comparison'),
                    _comparisonTable(_reports!),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.tealCyan,
          ),
        ),
      );

  Widget _detailCard(LandmarkBenchmarkReport r) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('Replay frames', '${r.totalReplayFrames}'),
            _kv('Processed', '${r.processedFrames}'),
            _kv('Invalid / dropped', '${r.invalidFrames}'),
            _kv('OOO skipped', '${r.outOfOrderSkipped}'),
            _kv('Outlier rejections', '${r.outlierRejections}'),
            _kv('Missing landmark frames', '${r.missingLandmarkFrames}'),
            const SizedBox(height: 8),
            _kv('Avg landmark disp.', _f(r.avgLandmarkDisplacement)),
            _kv('RMS landmark disp.', _f(r.rmsLandmarkDisplacement)),
            _kv('Jitter wrists', _f(r.jitterWrists)),
            _kv('Jitter ankles', _f(r.jitterAnkles)),
            _kv('Jitter shoulders', _f(r.jitterShoulders)),
            _kv('Jitter hips', _f(r.jitterHips)),
            const SizedBox(height: 8),
            _kv('Avg angle Δ', _f(r.avgAngleVariation)),
            _kv('Max angle Δ', _f(r.maxAngleVariation)),
            _kv('RMS angle Δ', _f(r.rmsAngleVariation)),
            _kv('Static hold angle RMS', _fNan(r.staticHoldAngleRms)),
            const SizedBox(height: 8),
            _kv('Avg response frames', _fNan(r.avgResponseFrames)),
            _kv('Avg response ms', _fNan(r.avgResponseMs)),
            const SizedBox(height: 8),
            _kv('Eval latency P50', '${r.evalLatencyP50Us} µs'),
            _kv('Eval latency P95', '${r.evalLatencyP95Us} µs'),
            _kv('Eval latency avg', '${r.evalLatencyAvgUs} µs'),
            _kv(
              'CPU / memory',
              r.cpuUsageAvailable || r.memoryUsageAvailable
                  ? 'available'
                  : 'not measured',
            ),
            if (r.isSynthetic)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Synthetic data — not valid for production accuracy claims.',
                  style: TextStyle(color: Colors.amber, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _comparisonTable(
    Map<LandmarkBenchmarkEvalMode, LandmarkBenchmarkReport> reports,
  ) {
    String col(LandmarkBenchmarkEvalMode m, String Function(LandmarkBenchmarkReport) pick) {
      final r = reports[m];
      if (r == null) return '—';
      return pick(r);
    }

    Widget row(String label, String Function(LandmarkBenchmarkReport) pick) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: Text(label, style: const TextStyle(fontSize: 12))),
            for (final m in LandmarkBenchmarkEvalMode.values)
              Expanded(
                child: Text(
                  col(m, pick),
                  style: const TextStyle(fontSize: 11),
                  textAlign: TextAlign.end,
                ),
              ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(flex: 2, child: Text('Metric', style: TextStyle(fontWeight: FontWeight.bold))),
                for (final m in LandmarkBenchmarkEvalMode.values)
                  Expanded(
                    child: Text(
                      m.name,
                      style: const TextStyle(fontSize: 10),
                      textAlign: TextAlign.end,
                    ),
                  ),
              ],
            ),
            const Divider(),
            row('RMS disp.', (r) => _f(r.rmsLandmarkDisplacement)),
            row('Wrist jitter', (r) => _f(r.jitterWrists)),
            row('RMS angle Δ', (r) => _f(r.rmsAngleVariation)),
            row('Outliers', (r) => '${r.outlierRejections}'),
            row('Eval P50 µs', (r) => '${r.evalLatencyP50Us}'),
            row('Eval P95 µs', (r) => '${r.evalLatencyP95Us}'),
            row('Resp. frames', (r) => _fNan(r.avgResponseFrames)),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(child: Text(k, style: const TextStyle(fontSize: 13))),
            Text(v, style: const TextStyle(fontSize: 13, fontFamily: 'monospace')),
          ],
        ),
      );

  String _f(double v) => v.toStringAsFixed(4);
  String _fNan(double v) => v.isNaN ? '—' : v.toStringAsFixed(2);
}