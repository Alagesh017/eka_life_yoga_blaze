/// Phase 16 classification per experimental feature (no device data => needs measurement).
enum FeatureProductionVerdict {
  safeForProduction,
  internalTestingOnly,
  needsAdditionalMeasurement,
  rejectDueToRegression,
}

class FeatureValidationRecord {
  const FeatureValidationRecord({
    required this.featureName,
    required this.verdict,
    required this.rationale,
  });

  final String featureName;
  final FeatureProductionVerdict verdict;
  final String rationale;
}

/// Default verdicts until device matrix sign-off (Phase 16).
abstract final class Phase16FeatureVerdicts {
  static const List<FeatureValidationRecord> defaults = [
    FeatureValidationRecord(
      featureName: 'Eval landmark filtering (one_euro / adaptive)',
      verdict: FeatureProductionVerdict.internalTestingOnly,
      rationale: 'Default raw; replay synthetic only — device A/B pending.',
    ),
    FeatureValidationRecord(
      featureName: 'Low-light adaptive preprocessing',
      verdict: FeatureProductionVerdict.needsAdditionalMeasurement,
      rationale: 'OFF by default; luma/landmark impact not validated on matrix.',
    ),
    FeatureValidationRecord(
      featureName: 'Direct YUV inference (no JPEG)',
      verdict: FeatureProductionVerdict.needsAdditionalMeasurement,
      rationale: 'Legacy JPEG remains default; fidelity/accuracy A/B pending.',
    ),
    FeatureValidationRecord(
      featureName: 'Profile A (legacy JPEG + raw eval)',
      verdict: FeatureProductionVerdict.safeForProduction,
      rationale: 'Current production configuration.',
    ),
  ];
}