part of 'routine_types_module.dart';

mixin RoutineTypesState {
  RxList<RoutineTypeModel> routineTypesList = <RoutineTypeModel>[].obs;

  RxBool isFetching = false.obs;
  RxString errorMessage = ''.obs;

  bool get hasData => routineTypesList.isNotEmpty;
}
