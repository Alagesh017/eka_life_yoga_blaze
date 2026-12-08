import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/core/config/globals.dart';
import '../../routine_types/controller/routine_types_module.dart';
import '../../routine_types/modal/routine_types_modal.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../../select_dates_page/services/select_days_service.dart';
import '../service/custom_routine_service.dart';

class CustomRoutineController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();

  final SelectDaysService daysService = Get.find<SelectDaysService>();
  final RoutineTypesController routineTypeController = Get.find();
  final CustomRoutineService customRoutineService = Get.find();

  final DateFormat df = DateFormat('dd/MM/yyyy');

  // Observable state
  final RxBool isSubmitting = false.obs;
  final RxBool submitted = false.obs;
  final RxBool dateTouched = false.obs;
  final RxBool isEdit = false.obs;
  final RxBool daysOpen = true.obs;
  final RxBool routineTypeTouched = false.obs;
  final RxBool difficultyTouched = false.obs;

  final Rxn<DateTime> startDate = Rxn<DateTime>();
  final Rxn<DateTime> endDate = Rxn<DateTime>();
  final RxSet<int> selectedDayIds = <int>{}.obs;
  final Rxn<RoutineTypeModel> selectedRoutineType = Rxn<RoutineTypeModel>();
  final Rxn<String> selectedDifficulty = Rxn<String>();
  final Rxn<String> userId = Rxn<String>();

  final Rx<Future<List<SelectDaysEntity>>> daysFuture =
      Rx<Future<List<SelectDaysEntity>>>(Future.value([]));

  // Constants
  static const routineTypeKey = 'routine_type_id';
  static const routineDifficultyKey = 'routine_difficulty';
  static const List<String> difficultyOptions = [
    'beginner',
    'intermediate',
    'advanced'
  ];

  @override
  void onInit() {
    super.onInit();
    daysFuture.value = daysService.fetchDays();
    _initializeData();
  }

  Future<void> _initializeData() async {
    try {
      await routineTypeController.fetchRoutineTypes();
    } catch (_) {
      // ignore errors
    }
    await restoreRoutineType();
    await restoreDifficulty();
    userId.value = Globals.sharedPreferences.getString('user_id');
  }

  Future<void> restoreRoutineType() async {
    final saved = Globals.sharedPreferences.getInt(routineTypeKey);
    if (saved == null) return;

    final found = routineTypeController.routineTypesList
        .firstWhereOrNull((rt) => rt.id == saved);
    if (found != null) {
      selectedRoutineType.value = found;
    }
  }

  Future<void> restoreDifficulty() async {
    final saved = Globals.sharedPreferences.getString(routineDifficultyKey);
    if (saved != null && difficultyOptions.contains(saved)) {
      selectedDifficulty.value = saved;
    }
  }

  Future<void> saveRoutineType(RoutineTypeModel? value) async {
    selectedRoutineType.value = value;
    routineTypeTouched.value = true;
    if (value != null) {
      await Globals.sharedPreferences.setInt(routineTypeKey, value.id);
    } else {
      await Globals.sharedPreferences.remove(routineTypeKey);
    }
  }

  Future<void> saveDifficulty(String? value) async {
    selectedDifficulty.value = value;
    difficultyTouched.value = true;
    if (value != null) {
      await Globals.sharedPreferences.setString(routineDifficultyKey, value);
    } else {
      await Globals.sharedPreferences.remove(routineDifficultyKey);
    }
  }

  void toggleDay(int dayId) {
    if (selectedDayIds.contains(dayId)) {
      selectedDayIds.remove(dayId);
    } else {
      selectedDayIds.add(dayId);
    }
  }

  bool isFormValid() {
    return formKey.currentState?.validate() ?? false;
  }

  String? validateRoutineName(String? value) {
    if (submitted.value) {
      if (value == null || value.trim().isEmpty) {
        return 'Routine name is required';
      }
      if (value.trim().length < 3) {
        return 'Name must be at least 3 characters';
      }
    }
    return null;
  }

  String? validateDescription(String? value) {
    if (submitted.value) {
      if (value == null || value.trim().isEmpty) {
        return 'Description is required';
      }
      if (value.trim().length < 10) {
        return 'Description must be at least 10 characters';
      }
    }
    return null;
  }

  String? getDateRangeError() {
    if (!dateTouched.value) return null;
    if (startDate.value == null) return 'Start date is required';
    if (endDate.value == null) return 'End date is required';
    if (endDate.value!.isBefore(startDate.value!)) {
      return 'End date must be after start date';
    }
    final diff = endDate.value!.difference(startDate.value!).inDays;
    if (diff < 6) {
      return 'Routine must be at least 7 days long';
    }
    return null;
  }

  String? getRoutineTypeError() {
    if (submitted.value && selectedRoutineType.value == null) {
      return 'Please select a routine type';
    }
    return null;
  }

  String? getDifficultyError() {
    if (submitted.value && selectedDifficulty.value == null) {
      return 'Please select a difficulty level';
    }
    return null;
  }

  String? getDaysError() {
    if (submitted.value && selectedDayIds.isEmpty) {
      return 'Please select at least one day';
    }
    return null;
  }

  Future<void> pickStartDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate.value ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      startDate.value = picked;
      dateTouched.value = true;
      if (endDate.value != null && endDate.value!.isBefore(picked)) {
        endDate.value = null;
      }
    }
  }

  Future<void> pickEndDate(BuildContext context) async {
    final first = startDate.value ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate.value ?? first.add(const Duration(days: 7)),
      firstDate: first,
      lastDate: first.add(const Duration(days: 365)),
    );
    if (picked != null) {
      endDate.value = picked;
      dateTouched.value = true;
    }
  }

  void clearForm() {
    nameController.clear();
    descriptionController.clear();
    startDate.value = null;
    endDate.value = null;
    selectedDayIds.clear();
    selectedRoutineType.value = null;
    selectedDifficulty.value = null;
    submitted.value = false;
    dateTouched.value = false;
    routineTypeTouched.value = false;
    difficultyTouched.value = false;
  }

  @override
  void onClose() {
    nameController.dispose();
    descriptionController.dispose();
    super.onClose();
  }
}
