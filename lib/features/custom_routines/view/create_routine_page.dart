// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../trainer_portal/view/trainer_routine_drawer.dart';
import '../../../app/core/config/globals.dart';
import '../../../styles/themes/app_button_theme.dart';
import '../../../styles/themes/app_colors.dart';
import '../../../utils/validations/validator.dart';
import '../../../widgets/custom_appbar.dart';
import '../../../widgets/drawer/view/drawer_view.dart';
import '../../routine_types/controller/routine_types_module.dart';
import '../../routine_types/modal/routine_types_modal.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../../select_dates_page/services/select_days_service.dart';
import '../widgets/description_field.dart';
import '../widgets/days_selection_field.dart';
import '../helpers/custom_routine_theme.dart';
import 'yoga_category_selection.dart';

class _SmartSpaceFormatter extends TextInputFormatter {
  const _SmartSpaceFormatter();
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final fixed = raw
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .replaceFirst(RegExp(r'^\s+'), '');
    final capped = fixed.length > 50 ? fixed.substring(0, 50) : fixed;
    return TextEditingValue(
      text: capped,
      selection: TextSelection.collapsed(offset: capped.length),
      composing: TextRange.empty,
    );
  }
}

// ignore: must_be_immutable
class CreateRoutinePage extends StatelessWidget {
  CreateRoutinePage({super.key, this.trainerAssignMemberUserId});

  /// When set, the yoga builder saves via trainer API and assigns to this member.
  final String? trainerAssignMemberUserId;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final RxInt _refreshTick = 0.obs;
  bool _initialized = false;

  String? userId;
  bool _isSubmitting = false;

  final DateFormat _df = DateFormat('dd/MM/yyyy');

  // ---------------------------------------------------------------
  // PROGRAM DURATION (replaces start / end date pickers)
  // start date = today, end date = today + (programDays - 1)
  // ---------------------------------------------------------------
  static const int _minProgramDays = 7;
  static const int _maxProgramDays = 365;
  static const int _defaultProgramDays = 30;
  static const List<int> _programDayPresets = [7, 14, 30, 60, 90, 120, 180, 360];
  static const _programDaysKey = 'routine_program_days';

  int _programDays = _defaultProgramDays;

  bool _daysOpen = true;
  final Set<int> _selectedDayIds = {};

  bool _submitted = false;
  bool _isEdit = false; // default

  final SelectDaysService _daysService = Get.find<SelectDaysService>();
  // ignore: non_constant_identifier_names
  final RoutineTypesController routine_type_controller = Get.find();
  late Future<List<SelectDaysEntity>> _daysFuture;

  // dynamic routine type model (from API)
  RoutineTypeModel? _selectedRoutineType;
  static const _routineTypeKey = 'routine_type_id';

  // difficulty dropdown (static enum-like values)
  static const List<String> _difficultyOptions = [
    'beginner',
    'intermediate',
    'advanced'
  ];
  String? _selectedDifficulty;
  static const _routineDifficultyKey = 'routine_difficulty';

  bool _routineTypeTouched = false;
  bool _difficultyTouched = false;

  void _triggerRebuild() {
    _refreshTick.value++;
  }

  String? _normalizeDifficulty(dynamic raw) {
    if (raw == null) return null;
    final v = raw.toString().trim().toLowerCase();
    if (v.isEmpty) return null;
    for (final opt in _difficultyOptions) {
      if (opt == v) return opt;
    }
    if (v.startsWith('beg')) return 'beginner';
    if (v.startsWith('int') || v == 'medium') return 'intermediate';
    if (v.startsWith('adv') || v == 'hard') return 'advanced';
    return null;
  }

  // ---------------- DATE HELPERS (derived from program days) ----------------
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Day 1 = today
  DateTime get _startDate => _today;

  /// Inclusive window: day N ends on today + (N - 1)
  DateTime get _endDate => _today.add(Duration(days: _programDays - 1));

  void _setProgramDays(int days) {
    _programDays = days.clamp(_minProgramDays, _maxProgramDays);
    _triggerRebuild();
  }

  void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    if (trainerAssignMemberUserId != null) {
      Globals.sharedPreferences.setBool("isEdit", false);
    }
    _daysFuture = _daysService.fetchDays();

    // fetch routine types and restore saved selection and difficulty
    Future.microtask(() async {
      try {
        await routine_type_controller.fetchRoutineTypes();
      } catch (_) {
        // ignore errors
      }
      await _restoreRoutineType();
      await _restoreDifficulty();
      await _restoreProgramDays();
      await _loadRoutineFromPrefs();
      _loadEditStatus();
    });

    _loadFromPreferences();
  }

  Future<void> _loadEditStatus() async {
    final isEdit = Globals.sharedPreferences.getBool("isEdit") ?? false;
    _isEdit = isEdit;
    _triggerRebuild();
  }

  Future<void> updateRoutineDataKeepingMetadata({
    required String name,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
    required List<int> daysList,
    required String difficultyLevel,
    required int routineType,
  }) async {
    final raw = Globals.sharedPreferences.getString("data");
    Map<String, dynamic> routine = {};
    if (raw != null) {
      routine = json.decode(raw);
    }
    final existingYogaMetadata = routine["yoga_metadata"];
    final existingRoutineYogaId = routine["routine_yoga_id"];

    routine["routine_yoga_name"] = name;
    routine["description"] = description;
    routine["start_Date"] = TimezoneUtils.localDateString(startDate);
    routine["end_date"] = TimezoneUtils.localDateString(endDate);
    routine["days_list"] = daysList;
    routine["difficulty_level"] = difficultyLevel;
    routine["routine_type"] = routineType;

    if (existingYogaMetadata != null) {
      routine["yoga_metadata"] = existingYogaMetadata;
    }
    if (existingRoutineYogaId != null) {
      routine["routine_yoga_id"] = existingRoutineYogaId;
    }

    await Globals.sharedPreferences.setString("data", json.encode(routine));
  }

  Future<void> _loadRoutineFromPrefs() async {
    final saved = Globals.sharedPreferences.getString("data");
    if (saved == null) return;

    final Map<String, dynamic> routine = json.decode(saved);

    _nameController.text = routine["routine_yoga_name"] ?? "";

    _descriptionController.text = routine["description"] ?? "";

    // Edit mode: derive program length from the saved start / end dates
    final savedStart = routine["start_Date"] != null
        ? DateTime.tryParse(routine["start_Date"].toString())
        : null;
    final savedEnd = routine["end_date"] != null
        ? DateTime.tryParse(routine["end_date"].toString())
        : null;
    if (savedStart != null && savedEnd != null) {
      final s = DateTime(savedStart.year, savedStart.month, savedStart.day);
      final e = DateTime(savedEnd.year, savedEnd.month, savedEnd.day);
      final diff = e.difference(s).inDays + 1;
      if (diff >= 1) {
        _programDays = diff.clamp(_minProgramDays, _maxProgramDays);
      }
    }

    if (routine["days_list"] != null) {
      _selectedDayIds
        ..clear()
        ..addAll(List<int>.from(routine["days_list"]));
    }

    final diff = _normalizeDifficulty(routine['difficulty_level']);
    if (diff != null) {
      _selectedDifficulty = diff;
      _difficultyTouched = true;
    }

    if (routine["routine_type"] != null) {
      final id = routine["routine_type"].toString();
      final list = routine_type_controller.routineTypesList;

      final match = list.firstWhereOrNull((e) => e.id.toString() == id);

      if (match != null) {
        _selectedRoutineType = match;
        _routineTypeTouched = true;
      }
    }
    _triggerRebuild();
  }

  Future<void> _loadFromPreferences() async {
    userId = trainerAssignMemberUserId ??
        Globals.sharedPreferences.getString('user_id');

    final stored =
        Globals.sharedPreferences.getStringList('days_ids') ?? <String>[];
    _selectedDayIds
      ..clear()
      ..addAll(stored.map((s) => int.tryParse(s)).whereType<int>());

    // legacy enum-based routine_type may be present; we ignore it now
    _triggerRebuild();
  }

  Future<void> _restoreRoutineType() async {
    final storedId = Globals.sharedPreferences.getString(_routineTypeKey);
    if (storedId == null) return;

    final list = routine_type_controller.routineTypesList;
    if (list.isEmpty) {
      return;
    }

    final match =
        list.firstWhereOrNull((e) => e.id.toString() == storedId.toString());

    if (match != null) {
      _selectedRoutineType = match;
      _triggerRebuild();
    }
  }

  Future<void> _restoreDifficulty() async {
    final stored = Globals.sharedPreferences.getString(_routineDifficultyKey);
    final normalized = _normalizeDifficulty(stored);
    if (normalized != null) {
      _selectedDifficulty = normalized;
      _triggerRebuild();
    }
  }

  Future<void> _restoreProgramDays() async {
    final stored = Globals.sharedPreferences.getInt(_programDaysKey);
    if (stored == null) return;
    _programDays = stored.clamp(_minProgramDays, _maxProgramDays);
    _triggerRebuild();
  }

  Future<void> _saveSelectedDayIds() async {
    await Globals.sharedPreferences.setStringList(
      'days_ids',
      _selectedDayIds.map((e) => e.toString()).toList(),
    );
  }

  Future<void> _saveRoutineType(RoutineTypeModel? type) async {
    if (type == null) {
      await Globals.sharedPreferences.remove(_routineTypeKey);
    } else {
      await Globals.sharedPreferences
          .setString(_routineTypeKey, type.id.toString());
    }
  }

  Future<void> _saveRoutineDifficulty(String? difficulty) async {
    if (difficulty == null) {
      await Globals.sharedPreferences.remove(_routineDifficultyKey);
    } else {
      await Globals.sharedPreferences
          .setString(_routineDifficultyKey, difficulty);
    }
  }

  Future<void> _saveProgramDays(int days) async {
    await Globals.sharedPreferences.setInt(_programDaysKey, days);
  }

  Future<void> _clearPersistedSelections() async {
    await Globals.sharedPreferences.remove('days_ids');
    await Globals.sharedPreferences.remove(_routineTypeKey);
    await Globals.sharedPreferences.remove(_routineDifficultyKey);
    await Globals.sharedPreferences.remove(_programDaysKey);
  }

  Future<void> _resetAll({bool clearPrefs = true}) async {
    if (clearPrefs) await _clearPersistedSelections();
    _selectedDayIds.clear();
    _selectedRoutineType = null;
    _routineTypeTouched = false;

    _selectedDifficulty = null;
    _difficultyTouched = false;

    _programDays = _defaultProgramDays;

    _nameController.text = '';
    _descriptionController.text = '';
    _daysOpen = true;

    _submitted = false;
    _isSubmitting = false;
    _triggerRebuild();
  }

  Future<void> _submitForm() async {
    final isTrainerMode =
        (Globals.sharedPreferences.getBool('isTrainerLoggedIn') ?? false) ||
            ((Globals.sharedPreferences.getString('trainer_access_token') ?? '')
                .isNotEmpty);
    final effectiveUserId = trainerAssignMemberUserId ?? userId;
    if (!isTrainerMode &&
        (effectiveUserId == null || effectiveUserId.trim().isEmpty)) {
      final message = trainerAssignMemberUserId != null
          ? 'Member not found. Please go back and select the member again.'
          : 'Please log in and try again.';
      Get.snackbar('User not found', message);
      return;
    }

    _submitted = true;
    _triggerRebuild();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedRoutineType == null) {
      Get.snackbar(
        'Missing field',
        'Please select a routine type.',
        backgroundColor: AppColors.orange,
        colorText: AppColors.white,
      );
      return;
    }

    if (_selectedDifficulty == null) {
      Get.snackbar(
        'Missing field',
        'Please select difficulty level.',
        backgroundColor: AppColors.orange,
        colorText: AppColors.white,
      );
      return;
    }

    if (_programDays < _minProgramDays || _programDays > _maxProgramDays) {
      Get.snackbar(
        'Invalid duration',
        'Program length must be between $_minProgramDays and $_maxProgramDays days.',
        backgroundColor: AppColors.orange,
        colorText: AppColors.white,
      );
      return;
    }

    // Dates are calculated from today based on the selected day count
    final startDate = _startDate;
    final endDate = _endDate;

    await updateRoutineDataKeepingMetadata(
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      startDate: startDate,
      endDate: endDate,
      daysList: _selectedDayIds.toList(),
      difficultyLevel: _selectedDifficulty!,
      routineType: _selectedRoutineType!.id,
    );

    _isSubmitting = true;
    _triggerRebuild();

    try {
      final List<SelectDaysEntity> allDays = await _daysFuture;
      final List<SelectDaysEntity> selectedDays =
          allDays.where((d) => _selectedDayIds.contains(d.id)).toList();

      final routineName = _nameController.text.trim();
      final description = _descriptionController.text.trim();
      final pickedType = _selectedRoutineType;
      final pickedDifficulty = _selectedDifficulty;

      await _clearPersistedSelections();

      final raw = Globals.sharedPreferences.getString("data");
      var isEdit = Globals.sharedPreferences.getBool("isEdit");
      isEdit ??= false;
      if (raw == null) {
        throw "Empty shared preference data";
      }

      final saved = json.decode(raw);

      var routineYogaId = saved["routine_yoga_id"];
      routineYogaId ??= 0;

      Get.to(() => YogaCategorySelectionPage(
          routineId: routineYogaId,
          routineName: routineName,
          description: description,
          startDate: startDate,
          endDate: endDate,
          selectedDays: selectedDays,
          routineType: pickedType!.id,
          routineDifficulty: pickedDifficulty,
          isEdit: isEdit,
          trainerMemberUserId: trainerAssignMemberUserId));
    } catch (e) {
      Get.snackbar(
        'Something went wrong',
        'Could not prepare the next step.',
        backgroundColor: AppColors.red,
        colorText: AppColors.white,
      );
    } finally {
      _isSubmitting = false;
      _triggerRebuild();
    }
  }

  // ---------------------------------------------------------------
  // PROGRAM DURATION SECTION (slider + preset chips + date preview)
  // ---------------------------------------------------------------
  Widget _buildProgramDurationSection(
      BuildContext context, Color accentColor, Color fieldTextColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CustomRoutineTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: CustomRoutineTheme.border(context),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.timelapse_rounded,
                  color: accentColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Program length',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: CustomRoutineTheme.headingText(context),
                  ),
                ),
              ),
              Text(
                '$_programDays days',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: fieldTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'How many days will you follow this routine? When the period ends, '
            'you\'ll choose a new routine.',
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              height: 1.4,
              color: CustomRoutineTheme.mutedText(context),
            ),
          ),
          const SizedBox(height: 8),
          Slider(
            value: _programDays.toDouble(),
            min: _minProgramDays.toDouble(),
            max: _maxProgramDays.toDouble(),
            divisions: _maxProgramDays - _minProgramDays,
            label: '$_programDays',
            activeColor: accentColor,
            onChanged: (v) {
              _setProgramDays(v.round());
              _saveProgramDays(_programDays);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$_minProgramDays',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: CustomRoutineTheme.mutedText(context))),
                Text('$_maxProgramDays',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: CustomRoutineTheme.mutedText(context))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _programDayPresets.map((preset) {
              final selected = _programDays == preset;
              return ChoiceChip(
                label: Text(
                  '$preset d',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: fieldTextColor,
                  ),
                ),
                selected: selected,
                selectedColor: accentColor.withValues(alpha: 0.2),
                onSelected: (_) {
                  _setProgramDays(preset);
                  _saveProgramDays(preset);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          // Calculated date range preview
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.event_available_rounded,
                    size: 18, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Starts today (${_df.format(_startDate)})  •  '
                    'Ends ${_df.format(_endDate)}',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: CustomRoutineTheme.headingText(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _ensureInitialized();
    final accentColor = CustomRoutineTheme.accent(context);
    final fieldTextColor = CustomRoutineTheme.headingText(context);

    return Obx(() {
      _refreshTick.value;
      return PopScope(
        canPop: true,
        onPopInvoked: (didPop) async {
          if (didPop) {
            await _resetAll(clearPrefs: true);
          }
        },
        child: Scaffold(
          backgroundColor: CustomRoutineTheme.pageBackground(context),
          appBar: CustomAppBar(
            title: trainerAssignMemberUserId != null
                ? (_isEdit
                    ? "Edit Routine (member)"
                    : "Create Routine (member)")
                : (_isEdit ? "Edit Routine" : "Create Routine"),
            showHomeButton: false,
            showMenu: true,
            showBackButton: true,
            onBackPressed: () async {
              await _resetAll(clearPrefs: true);
              if (trainerAssignMemberUserId != null) {
                if (context.mounted) context.go(Routes.trainerHome);
              } else {
                Get.back();
              }
            },
          ),
          endDrawer: trainerAssignMemberUserId != null
              ? TrainerRoutineDrawer(
                  onTrainerPanel: () async {
                    await _resetAll(clearPrefs: true);
                    if (context.mounted) context.go(Routes.trainerHome);
                  },
                )
              : CustomDrawer(),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header section
                      Text(
                        'Routine Details',
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: CustomRoutineTheme.headingText(context),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Fill in the information below to create your custom routine',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: CustomRoutineTheme.mutedText(context),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Name Field
                      TextFormField(
                        controller: _nameController,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        inputFormatters: const [_SmartSpaceFormatter()],
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: fieldTextColor,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Routine Name',
                          hintText: 'e.g., Morning Energy Flow',
                          labelStyle: GoogleFonts.poppins(
                            fontSize: 14,
                            color: CustomRoutineTheme.mutedText(context),
                            fontWeight: FontWeight.w500,
                          ),
                          floatingLabelStyle: GoogleFonts.poppins(
                            fontSize: 16,
                            color: fieldTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 14,
                            color: CustomRoutineTheme.subtleText(context),
                          ),
                          prefixIcon: Container(
                            margin: const EdgeInsets.all(12),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.spa_outlined,
                              color: accentColor,
                              size: 20,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 18,
                            horizontal: 16,
                          ),
                          filled: true,
                          fillColor: CustomRoutineTheme.cardSurface(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: CustomRoutineTheme.border(context),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: CustomRoutineTheme.border(context),
                              width: 1.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: accentColor,
                              width: 2,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.red,
                              width: 1.5,
                            ),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.red,
                              width: 2,
                            ),
                          ),
                        ),
                        validator: nameValidator,
                      ),
                      const SizedBox(height: 20),
                      DescriptionField(
                        controller: _descriptionController,
                        accentColor: accentColor,
                      ),
                      const SizedBox(height: 20),

                      // Category Section
                      Text(
                        'Category & Level',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: CustomRoutineTheme.headingText(context),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // -------------------------
                      // DYNAMIC ROUTINE TYPE DROPDOWN
                      // -------------------------
                      Obx(() {
                        _refreshTick.value;
                        final list = routine_type_controller.routineTypesList;
                        if (routine_type_controller.isFetching.value &&
                            list.isEmpty) {
                          return const SizedBox(
                            height: 56,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        if (routine_type_controller.errorMessage.isNotEmpty &&
                            list.isEmpty) {
                          return InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Routine Type',
                              hintText: 'Select',
                              prefixIcon: Icon(Icons.fitness_center,
                                  color: accentColor),
                              filled: true,
                              fillColor:
                                  CustomRoutineTheme.cardSurface(context),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: CustomRoutineTheme.border(context)),
                              ),
                            ),
                            child: Text(
                              'Failed to load routine types',
                              style: GoogleFonts.poppins(color: AppColors.red),
                            ),
                          );
                        }

                        final selectedTypeId = _selectedRoutineType?.id;
                        final validTypeId = selectedTypeId != null &&
                                list.any((t) => t.id == selectedTypeId)
                            ? selectedTypeId
                            : null;

                        return DropdownButtonFormField<int>(
                          value: validTypeId,
                          dropdownColor:
                              CustomRoutineTheme.cardSurface(context),
                          menuMaxHeight: 320,
                          isExpanded: true,
                          autovalidateMode: (_routineTypeTouched || _submitted)
                              ? AutovalidateMode.always
                              : AutovalidateMode.disabled,
                          onTap: () {
                            _routineTypeTouched = true;
                            _triggerRebuild();
                          },
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: CustomRoutineTheme.headingText(context),
                          ),
                          decoration: InputDecoration(
                            labelText: 'Routine Type',
                            hintText: 'Select routine type',
                            labelStyle: GoogleFonts.poppins(
                              fontSize: 14,
                              color: CustomRoutineTheme.mutedText(context),
                              fontWeight: FontWeight.w500,
                            ),
                            floatingLabelStyle: GoogleFonts.poppins(
                              fontSize: 16,
                              color: fieldTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 14,
                              color: CustomRoutineTheme.subtleText(context),
                            ),
                            prefixIcon: Container(
                              margin: const EdgeInsets.all(12),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.fitness_center,
                                color: accentColor,
                                size: 20,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 18,
                              horizontal: 16,
                            ),
                            filled: true,
                            fillColor: CustomRoutineTheme.cardSurface(context),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: CustomRoutineTheme.border(context),
                                width: 1.5,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: CustomRoutineTheme.border(context),
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: accentColor,
                                width: 2,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.red,
                                width: 1.5,
                              ),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.red,
                                width: 2,
                              ),
                            ),
                          ),
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: CustomRoutineTheme.mutedText(context),
                            size: 24,
                          ),
                          items: list.map((type) {
                            return DropdownMenuItem<int>(
                              value: type.id,
                              child: Text(
                                type.routineType,
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: list.isEmpty
                              ? null
                              : (id) async {
                                  _routineTypeTouched = true;
                                  _selectedRoutineType = id == null
                                      ? null
                                      : list.firstWhereOrNull(
                                          (t) => t.id == id,
                                        );
                                  _triggerRebuild();
                                  await _saveRoutineType(_selectedRoutineType);
                                },
                          validator: (val) {
                            if (!(_routineTypeTouched || _submitted)) {
                              return null;
                            }
                            return val == null
                                ? 'Please select a routine type'
                                : null;
                          },
                        );
                      }),

                      const SizedBox(height: 16),

                      // -------------------------
                      // DIFFICULTY DROPDOWN (static values)
                      // -------------------------
                      Obx(() {
                        _refreshTick.value;
                        final diffValue =
                            _selectedDifficulty != null &&
                                    _difficultyOptions
                                        .contains(_selectedDifficulty)
                                ? _selectedDifficulty
                                : null;
                        return DropdownButtonFormField<String>(
                        value: diffValue,
                        dropdownColor:
                            CustomRoutineTheme.cardSurface(context),
                        menuMaxHeight: 280,
                        isExpanded: true,
                        autovalidateMode: (_difficultyTouched || _submitted)
                            ? AutovalidateMode.always
                            : AutovalidateMode.disabled,
                        onTap: () {
                          _difficultyTouched = true;
                          _triggerRebuild();
                        },
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: CustomRoutineTheme.headingText(context),
                        ),
                        decoration: InputDecoration(
                          labelText: 'Difficulty Level',
                          hintText: 'Select difficulty',
                          labelStyle: GoogleFonts.poppins(
                            fontSize: 14,
                            color: CustomRoutineTheme.mutedText(context),
                            fontWeight: FontWeight.w500,
                          ),
                          floatingLabelStyle: GoogleFonts.poppins(
                            fontSize: 16,
                            color: fieldTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 14,
                            color: CustomRoutineTheme.subtleText(context),
                          ),
                          prefixIcon: Container(
                            margin: const EdgeInsets.all(12),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.bar_chart_rounded,
                              color: accentColor,
                              size: 20,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 18,
                            horizontal: 16,
                          ),
                          filled: true,
                          fillColor: CustomRoutineTheme.cardSurface(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: CustomRoutineTheme.border(context),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: CustomRoutineTheme.border(context),
                              width: 1.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: accentColor,
                              width: 2,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.red,
                              width: 1.5,
                            ),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.red,
                              width: 2,
                            ),
                          ),
                        ),
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: CustomRoutineTheme.mutedText(context),
                          size: 24,
                        ),
                        items: _difficultyOptions.map((d) {
                          // Capitalize label for display
                          final label = d[0].toUpperCase() + d.substring(1);
                          return DropdownMenuItem<String>(
                            value: d,
                            child: Text(
                              label,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) async {
                          _difficultyTouched = true;
                          _selectedDifficulty = val;
                          _triggerRebuild();
                          await _saveRoutineDifficulty(val);
                        },
                        validator: (val) {
                          if (!(_difficultyTouched || _submitted)) return null;
                          return val == null
                              ? 'Please select difficulty'
                              : null;
                        },
                      );
                      }),

                      const SizedBox(height: 24),

                      // Schedule Section
                      Text(
                        'Schedule',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: CustomRoutineTheme.headingText(context),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // -------------------------
                      // PROGRAM DURATION (days selector)
                      // -------------------------
                      _buildProgramDurationSection(
                        context,
                        accentColor,
                        fieldTextColor,
                      ),

                      const SizedBox(height: 20),
                      DaysSelectionField(
                        daysFuture: _daysFuture,
                        daysOpen: _daysOpen,
                        selectedDayIds: _selectedDayIds,
                        onToggleOpen: () {
                          _daysOpen = !_daysOpen;
                          _triggerRebuild();
                        },
                        onSelectAll: (days) {
                          _selectedDayIds
                            ..clear()
                            ..addAll(days.map((e) => e.id));
                          _saveSelectedDayIds();
                          _triggerRebuild();
                        },
                        onClear: () {
                          _selectedDayIds.clear();
                          _saveSelectedDayIds();
                          _triggerRebuild();
                        },
                        onToggleDay: (id, checked) {
                          if (checked) {
                            _selectedDayIds.add(id);
                          } else {
                            _selectedDayIds.remove(id);
                          }
                          _saveSelectedDayIds();
                          _triggerRebuild();
                        },
                        initiallyOpen: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: CustomRoutineTheme.cardSurface(context),
              boxShadow: [
                BoxShadow(
                  color: CustomRoutineTheme.cardShadow(context),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitForm,
                    style: AppButtonTheme.primaryActionStyle(
                      Theme.of(context).brightness,
                    ).copyWith(
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Continue',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  letterSpacing: 0.3,
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 20,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}