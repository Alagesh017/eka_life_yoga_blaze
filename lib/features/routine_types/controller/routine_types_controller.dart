part of 'routine_types_module.dart';

class RoutineTypesController extends GetxController with RoutineTypesState {
  final RoutineTypesService service;

  RoutineTypesController(this.service);

  @override
  void onInit() {
    super.onInit();
    fetchRoutineTypes();
  }

  Future<void> fetchRoutineTypes() async {
    errorMessage.value = '';

    // Fast path: hydrate from cache (or empty) and drop the spinner.
    // `fetchRoutineTypesCached` no longer blocks on the network when there
    // is no cache yet — it returns immediately and the network call runs
    // in the background. We chain a separate fetch here so the in-memory
    // list updates reactively when fresh data arrives.
    try {
      final cached = await service.fetchRoutineTypesCached();
      routineTypesList.assignAll(cached);
    } catch (e) {
      errorMessage.value = 'Failed to fetch routine types';
    } finally {
      isFetching.value = false;
    }

    // ignore: discarded_futures
    service.fetchRoutineTypes().then((fresh) {
      if (fresh.isNotEmpty) routineTypesList.assignAll(fresh);
    }).catchError((Object e) {
      // Background refresh failures are silent — user already sees cached
      // (or empty) state.
    });
  }
}
