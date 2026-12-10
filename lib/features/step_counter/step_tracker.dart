import 'repository/health_step_counter_repository.dart';
import 'repository/step_counter_repository.dart';

/// Thin facade kept for existing UI — delegates to [StepCounterRepository].
abstract class StepTracker {
  factory StepTracker() => _RepositoryStepTracker();

  Future<int> getTodaySteps();
  Stream<int> watchTodaySteps();
}

class _RepositoryStepTracker implements StepTracker {
  final StepCounterRepository _repo = StepCounterRepositoryProvider.instance;

  @override
  Future<int> getTodaySteps() async {
    final data = await _repo.refreshTodaySteps();
    return data.steps;
  }

  @override
  Stream<int> watchTodaySteps() async* {
    await for (final data in _repo.watchTodaySteps()) {
      yield data.steps;
    }
  }
}