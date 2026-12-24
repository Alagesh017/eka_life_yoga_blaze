/// Labels for Phase 12 landmark recordings (manual / device — not synthetic).
enum LowLightMeasurementScenario {
  brightIndoor,
  normalIndoor,
  moderatelyDim,
  lowLight,
  unevenLighting,
  backlit,
  partialShadow,
}

extension LowLightMeasurementScenarioLabel on LowLightMeasurementScenario {
  String get storageKey => name;

  String get label => switch (this) {
        LowLightMeasurementScenario.brightIndoor => 'Bright indoor',
        LowLightMeasurementScenario.normalIndoor => 'Normal indoor',
        LowLightMeasurementScenario.moderatelyDim => 'Moderately dim',
        LowLightMeasurementScenario.lowLight => 'Low light',
        LowLightMeasurementScenario.unevenLighting => 'Uneven lighting',
        LowLightMeasurementScenario.backlit => 'Backlit',
        LowLightMeasurementScenario.partialShadow => 'Partial shadow',
      };
}