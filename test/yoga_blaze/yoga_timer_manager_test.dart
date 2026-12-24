import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga/yoga_calculation/calculation.dart';
import 'package:eka_life_yoga/features/yoga_blaze/session/yoga_timer_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('YogaTimerManager', () {
    late YogaTimerManager manager;

    setUp(() {
      manager = YogaTimerManager();
      Calculation.timer
        ..stop()
        ..reset();
      Calculation.maxAccuracy = 0;
      Calculation.accuracy = 0;
    });

    tearDown(() {
      manager.dispose();
    });

    test('session elapsed increments while running', () async {
      manager.startSessionElapsed();
      await Future<void>.delayed(const Duration(milliseconds: 2100));
      expect(manager.sessionElapsedSeconds.value, greaterThanOrEqualTo(2));
      manager.pauseSessionElapsed();
      final frozen = manager.sessionElapsedSeconds.value;
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      expect(manager.sessionElapsedSeconds.value, frozen);
    });

    test('captureSnapshot reads hold and session elapsed', () {
      manager.sessionElapsedSeconds.value = 42;
      Calculation.timer.start();
      final snap = manager.captureSnapshot();
      expect(snap.sessionElapsedSeconds, 42);
      expect(snap.holdSeconds, greaterThanOrEqualTo(0));
    });
  });
}
