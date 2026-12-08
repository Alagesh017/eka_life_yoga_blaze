/// Loading copy for educer yoga network / AI flows.
enum YogaLoaderScenario {
  yogaLogic,
  yogaExercises,
  activityHistory,
  spinPoses,
  preparingShare,
  cameraStarting,
  poseEngine,
  switchingCamera,
  fetchingSuggestions,
  submittingFeedback,
  generic,
}

extension YogaLoaderScenarioCopy on YogaLoaderScenario {
  String get headline {
    switch (this) {
      case YogaLoaderScenario.yogaLogic:
        return 'Preparing your AI yoga coach';
      case YogaLoaderScenario.yogaExercises:
        return 'Loading yoga exercises';
      case YogaLoaderScenario.activityHistory:
        return 'Loading your activity';
      case YogaLoaderScenario.spinPoses:
        return 'Loading spin poses';
      case YogaLoaderScenario.preparingShare:
        return 'Preparing your card';
      case YogaLoaderScenario.cameraStarting:
        return 'Starting camera';
      case YogaLoaderScenario.poseEngine:
        return 'Warming up pose tracking';
      case YogaLoaderScenario.switchingCamera:
        return 'Switching camera';
      case YogaLoaderScenario.fetchingSuggestions:
        return 'Fetching suggestions';
      case YogaLoaderScenario.submittingFeedback:
        return 'Sending feedback';
      case YogaLoaderScenario.generic:
        return 'Please wait';
    }
  }

  List<String> get statusLines {
    switch (this) {
      case YogaLoaderScenario.yogaLogic:
        return const [
          'Connecting to AI server…',
          'Fetching yoga movement logic…',
          'Compiling pose rules…',
          'Calibrating accuracy engine…',
          'Almost ready to start…',
        ];
      case YogaLoaderScenario.yogaExercises:
        return const [
          'Fetching exercise catalog…',
          'Syncing categories…',
          'Almost there…',
        ];
      case YogaLoaderScenario.activityHistory:
        return const [
          'Loading your sessions…',
          'Crunching stats…',
          'Almost there…',
        ];
      case YogaLoaderScenario.spinPoses:
        return const [
          'Loading pose library…',
          'Shuffling the wheel…',
        ];
      case YogaLoaderScenario.preparingShare:
        return const [
          'Rendering share artwork…',
          'Polishing your stats…',
        ];
      case YogaLoaderScenario.cameraStarting:
        return const [
          'Requesting camera access…',
          'Opening lens…',
          'Stabilizing preview…',
        ];
      case YogaLoaderScenario.poseEngine:
        return const [
          'Starting ML pose model…',
          'Aligning body landmarks…',
          'Getting ready…',
        ];
      case YogaLoaderScenario.switchingCamera:
        return const [
          'Releasing previous lens…',
          'Opening new camera…',
        ];
      case YogaLoaderScenario.fetchingSuggestions:
        return const [
          'Loading feedback options…',
        ];
      case YogaLoaderScenario.submittingFeedback:
        return const [
          'Uploading your feedback…',
        ];
      case YogaLoaderScenario.generic:
        return const [
          'Working on it…',
        ];
    }
  }
}
