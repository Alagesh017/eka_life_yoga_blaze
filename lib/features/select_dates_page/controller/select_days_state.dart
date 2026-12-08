part of 'select_days_module.dart';

mixin SelectDaysState {
  RxList<SelectDaysEntity> daysList = <SelectDaysEntity>[].obs;
  RxList<int> selectedDayIds = <int>[].obs;

  RxBool isFetching = false.obs;
  RxString errorMessage = ''.obs;

  bool get hasData => daysList.isNotEmpty;
}
