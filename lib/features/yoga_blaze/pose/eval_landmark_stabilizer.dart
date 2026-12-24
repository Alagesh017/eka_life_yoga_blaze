import '../../yoga_practice/pose/pose_landmark.dart';
import 'eval_landmark_filter_config.dart';
import 'one_euro_filter.dart';
import 'pose_landmark_full.dart';

/// Per-run counters for debug replay benchmarks (not used in production).
class EvalLandmarkFilterStats {
  int processedFrames = 0;
  int outOfOrderSkipped = 0;
  int outlierRejections = 0;
  int emptyInputFrames = 0;

  void reset() {
    processedFrames = 0;
    outOfOrderSkipped = 0;
    outlierRejections = 0;
    emptyInputFrames = 0;
  }
}

/// Optional evaluation-side stabilization (default: raw passthrough).
class EvalLandmarkStabilizer {
  EvalLandmarkStabilizer([
    EvalLandmarkFilterConfig? config,
    this.stats,
  ]) : config = config ?? EvalLandmarkFilterConfig.load();

  EvalLandmarkFilterConfig config;
  final EvalLandmarkFilterStats? stats;

  int? _lastTimestampMs;
  List<PoseLandmark> _state = const [];
  DateTime? _lastGoodAt;

  final List<OneEuroFilter1D> _euroX = [];
  final List<OneEuroFilter1D> _euroY = [];
  final List<OneEuroFilter1D> _euroZ = [];

  void reloadConfig() {
    config = EvalLandmarkFilterConfig.load();
    if (config.mode == EvalLandmarkFilterMode.raw) {
      reset();
    }
  }

  void reset() {
    _lastTimestampMs = null;
    _state = const [];
    _lastGoodAt = null;
    for (final f in _euroX) {
      f.reset();
    }
    for (final f in _euroY) {
      f.reset();
    }
    for (final f in _euroZ) {
      f.reset();
    }
  }

  /// Returns landmarks for evaluation (raw copy when mode is [EvalLandmarkFilterMode.raw]).
  List<PoseLandmark> process(PoseLandmarkFrame frame) {
    final rawFull = PoseLandmarkFull.sparseToFull(frame.landmarks);

    if (config.mode == EvalLandmarkFilterMode.raw) {
      _lastTimestampMs = frame.timestampMs;
      stats?.processedFrames++;
      return rawFull;
    }

    if (_lastTimestampMs != null) {
      final gap = frame.timestampMs - _lastTimestampMs!;
      if (gap < 0) {
        stats?.outOfOrderSkipped++;
        stats?.processedFrames++;
        return _state.length == kPoseLandmarkCount ? _state : rawFull;
      }
      if (gap > config.maxTimeGapMs) {
        reset();
      }
    }
    final previousTimestampMs = _lastTimestampMs;

    if (frame.landmarks.isEmpty) {
      _lastTimestampMs = frame.timestampMs;
      stats?.emptyInputFrames++;
      stats?.processedFrames++;
      return _holdOrEmpty();
    }

    final result = switch (config.mode) {
      EvalLandmarkFilterMode.oneEuro =>
        _oneEuro(frame.timestampMs, previousTimestampMs, rawFull),
      EvalLandmarkFilterMode.adaptiveLowPass => _adaptiveLowPass(rawFull),
      EvalLandmarkFilterMode.raw => rawFull,
    };

    _lastTimestampMs = frame.timestampMs;
    stats?.processedFrames++;
    return result;
  }

  List<PoseLandmark> _holdOrEmpty() {
    if (_state.isNotEmpty &&
        _lastGoodAt != null &&
        DateTime.now().difference(_lastGoodAt!) <
            Duration(milliseconds: config.lowConfidenceHoldMs)) {
      return _state;
    }
    if (_state.isEmpty) return const [];
    _state = const [];
    return const [];
  }

  void _ensureEuroFilters(int index) {
    while (_euroX.length <= index) {
      final idx = _euroX.length;
      final ext = EvalLandmarkFilterConfig.extremityIndices.contains(idx);
      final beta = ext ? config.oneEuroBetaExtremity : config.oneEuroBeta;
      _euroX.add(
        OneEuroFilter1D(
          minCutoff: config.oneEuroMinCutoff,
          beta: beta,
          derivativeCutoff: config.oneEuroDerivativeCutoff,
        ),
      );
      _euroY.add(
        OneEuroFilter1D(
          minCutoff: config.oneEuroMinCutoff,
          beta: beta,
          derivativeCutoff: config.oneEuroDerivativeCutoff,
        ),
      );
      _euroZ.add(
        OneEuroFilter1D(
          minCutoff: config.oneEuroMinCutoff,
          beta: beta,
          derivativeCutoff: config.oneEuroDerivativeCutoff,
        ),
      );
    }
  }

  List<PoseLandmark> _oneEuro(
    int timestampMs,
    int? previousTimestampMs,
    List<PoseLandmark> rawFull,
  ) {
    final t = timestampMs / 1000.0;
    final tPrev = previousTimestampMs != null
        ? previousTimestampMs / 1000.0
        : null;

    final out = List<PoseLandmark>.generate(kPoseLandmarkCount, (i) {
      final raw = rawFull[i];
      final conf = _confidence(raw);
      if (conf < config.minConfidence) {
        if (_state.length == kPoseLandmarkCount) return _state[i];
        return raw;
      }

      final prev = _state.length == kPoseLandmarkCount ? _state[i] : raw;
      if (!_passesOutlierCheck(prev, raw)) {
        stats?.outlierRejections++;
        return prev;
      }

      _ensureEuroFilters(i);
      return PoseLandmark(
        index: i,
        x: _euroX[i].filter(raw.x, t, tPrev),
        y: _euroY[i].filter(raw.y, t, tPrev),
        z: _euroZ[i].filter(raw.z, t, tPrev),
        visibility: raw.visibility,
        presence: raw.presence,
      );
    }, growable: false);

    _state = out;
    _lastGoodAt = DateTime.now();
    return out;
  }

  List<PoseLandmark> _adaptiveLowPass(List<PoseLandmark> rawFull) {
    if (_state.isEmpty || _state.length != kPoseLandmarkCount) {
      _state = rawFull;
      _lastGoodAt = DateTime.now();
      return _state;
    }

    final out = List<PoseLandmark>.generate(kPoseLandmarkCount, (i) {
      final raw = rawFull[i];
      final prev = _state[i];
      final conf = _confidence(raw);
      if (conf < config.minConfidence) return prev;

      if (!_passesOutlierCheck(prev, raw)) {
        stats?.outlierRejections++;
        return prev;
      }

      final ext = EvalLandmarkFilterConfig.extremityIndices.contains(i);
      final baseAlpha =
          ext ? config.adaptiveAlphaExtremity : config.adaptiveAlphaCore;
      final alpha = (baseAlpha * conf.clamp(0.2, 1.0)).clamp(0.08, 0.85);

      return PoseLandmark(
        index: i,
        x: prev.x + (raw.x - prev.x) * alpha,
        y: prev.y + (raw.y - prev.y) * alpha,
        z: prev.z + (raw.z - prev.z) * alpha,
        visibility:
            prev.visibility + (raw.visibility - prev.visibility) * alpha,
        presence: prev.presence + (raw.presence - prev.presence) * alpha,
      );
    }, growable: false);

    _state = out;
    _lastGoodAt = DateTime.now();
    return out;
  }

  double _confidence(PoseLandmark l) =>
      l.visibility > l.presence ? l.visibility : l.presence;

  bool _passesOutlierCheck(PoseLandmark prev, PoseLandmark next) {
    final dx = next.x - prev.x;
    final dy = next.y - prev.y;
    final dist = dx * dx + dy * dy;
    final max = config.maxOutlierNormStep;
    return dist <= max * max;
  }
}