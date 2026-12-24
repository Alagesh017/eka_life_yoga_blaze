enum FullBodyVisibilityState {
  fullBodyVisible,
  bodyPartiallyVisible,
  bodyNotDetected,
  detectionUncertain,
}

extension FullBodyVisibilityStateX on FullBodyVisibilityState {
  bool get showSkeleton => this == FullBodyVisibilityState.fullBodyVisible;

  String get defaultUserMessage => switch (this) {
        FullBodyVisibilityState.fullBodyVisible => '',
        FullBodyVisibilityState.bodyNotDetected =>
          'Please move into the camera view.',
        FullBodyVisibilityState.bodyPartiallyVisible ||
        FullBodyVisibilityState.detectionUncertain =>
          'Please fit your full body inside the camera view.',
      };
}