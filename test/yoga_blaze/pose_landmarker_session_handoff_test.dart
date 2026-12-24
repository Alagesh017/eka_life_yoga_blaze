import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_landmarker_service.dart';

void main() {
  test('PoseLandmarkerService is singleton with synchronous session retain', () {
    final oldScreen = PoseLandmarkerService();
    final newScreen = PoseLandmarkerService();
    expect(identical(oldScreen, newScreen), isTrue);

    final startCount = oldScreen.practiceSessionCount;
    newScreen.retainPracticeSession();
    expect(newScreen.practiceSessionCount, startCount + 1);
    oldScreen.retainPracticeSession();
    expect(oldScreen.practiceSessionCount, startCount + 2);
  });
}