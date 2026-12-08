// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'dart:convert';

import '../../../app/common/widgets_lib/shared_widgets/glass_bottom_nav_bar.dart';
import '../../../app/core/services/app_update_service.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/navigation/routes/routes.dart';
import '../../../styles/themes/app_colors.dart';
import '../service/trainer_portal_service.dart';

class TrainerHomeScreen extends StatefulWidget {
  const TrainerHomeScreen({super.key});

  @override
  State<TrainerHomeScreen> createState() => _TrainerHomeScreenState();
}

class _TrainerHomeScreenState extends State<TrainerHomeScreen> {
  final TrainerPortalService _service = TrainerPortalService();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  int _tabIndex = 0;
  bool _loading = true;
  bool _loadingRoutines = false;
  bool _loadingMonitoring = false;
  String _selectedMonitoringUserId = 'all';
  String? _error;
  String? _monitoringError;
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _trainerRoutines = [];
  final Map<String, Map<String, dynamic>> _memberActivityByUser = {};

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.fetchMembers(search: _searchCtrl.text);
      setState(() {
        _members = data;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadTrainerRoutines() async {
    setState(() => _loadingRoutines = true);
    try {
      final data = await _service.fetchTrainerRoutines();
      setState(() => _trainerRoutines = data);
    } catch (_) {
      setState(() => _trainerRoutines = []);
    } finally {
      if (mounted) {
        setState(() => _loadingRoutines = false);
      }
    }
  }

  Future<void> _loadMonitoringData() async {
    if (_members.isEmpty) {
      await _loadMembers();
    }
    if (_members.isEmpty) return;

    setState(() {
      _loadingMonitoring = true;
      _monitoringError = null;
    });

    try {
      final ids = _members
          .map((m) => m['user_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      final responses = await Future.wait(
        ids.map((id) async {
          try {
            final res = await _service.fetchMemberActivity(id);
            return MapEntry(id, Map<String, dynamic>.from(res));
          } catch (_) {
            return MapEntry<String, Map<String, dynamic>>(id, {});
          }
        }),
      );

      if (!mounted) return;
      setState(() {
        _memberActivityByUser
          ..clear()
          ..addEntries(responses);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _monitoringError = '$e');
    } finally {
      if (mounted) {
        setState(() => _loadingMonitoring = false);
      }
    }
  }

  Future<void> _logoutTrainer() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        title: const Text('Logout'),
        content:
            const Text('Are you sure you want to logout from trainer panel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red600,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (shouldLogout != true) return;

    await Globals.sharedPreferences.remove('trainer_access_token');
    await Globals.sharedPreferences.remove('trainer_refresh_token');
    await Globals.sharedPreferences.setBool('isTrainerLoggedIn', false);
    if (!mounted) return;
    context.go(Routes.welcome);
  }

  Future<void> _openAssignRoutineForMember(Map<String, dynamic> member) async {
    final userId = member['user_id']?.toString() ?? '';
    if (userId.isEmpty) return;

    List<Map<String, dynamic>> routines =
        List<Map<String, dynamic>>.from(_trainerRoutines);
    if (routines.isEmpty) {
      await _loadTrainerRoutines();
      routines = List<Map<String, dynamic>>.from(_trainerRoutines);
    }

    if (!mounted) return;
    if (routines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No trainer routines found. Create one first.')),
      );
      return;
    }

    int? selectedRoutineId;
    String? selectedRoutineName;
    String? localError;
    final memberName = _displayName(member);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setLocalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.teal50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_rounded,
                  color: AppColors.teal800,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Assign routine to $memberName',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose one routine from your trainer routines list.',
                  style: TextStyle(color: AppColors.grey600, fontSize: 13),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedRoutineId,
                  isExpanded: true,
                  menuMaxHeight: 280,
                  decoration: InputDecoration(
                    labelText: 'Select routine',
                    filled: true,
                    fillColor: AppColors.grey100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide:
                          BorderSide(color: AppColors.primaryColor, width: 1.5),
                    ),
                  ),
                  items: routines
                      .map((r) {
                        final id = int.tryParse('${r['routine_yoga_id']}');
                        final name =
                            r['routine_yoga_name']?.toString() ?? 'Routine';
                        final level =
                            r['difficulty_level']?.toString() ?? 'beginner';
                        if (id == null) return null;
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(
                            '$name  •  ${level.toUpperCase()}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      })
                      .whereType<DropdownMenuItem<int>>()
                      .toList(),
                  onChanged: (value) {
                    setLocalState(() {
                      selectedRoutineId = value;
                      selectedRoutineName = routines
                          .firstWhere(
                            (r) =>
                                int.tryParse('${r['routine_yoga_id']}') ==
                                value,
                            orElse: () => <String, dynamic>{},
                          )['routine_yoga_name']
                          ?.toString();
                      localError = null;
                    });
                  },
                ),
                if (selectedRoutineName != null &&
                    selectedRoutineName!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.teal50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.teal100),
                    ),
                    child: Text(
                      'Selected: $selectedRoutineName',
                      style: const TextStyle(
                        color: AppColors.teal800,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                if (localError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    localError!,
                    style:
                        const TextStyle(color: AppColors.red600, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (selectedRoutineId == null) {
                  setLocalState(() => localError = 'Please select a routine');
                  return;
                }
                try {
                  await _service.assignRoutine(
                    userId: userId,
                    routineId: selectedRoutineId!,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        selectedRoutineName == null
                            ? 'Routine assigned successfully'
                            : 'Assigned "$selectedRoutineName" successfully',
                      ),
                    ),
                  );
                  await _loadMembers();
                } catch (e) {
                  setLocalState(() => localError = '$e');
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateRoutineFlow() async {
    await Globals.sharedPreferences.remove('data');
    await Globals.sharedPreferences.setBool('isEdit', false);
    if (!mounted) return;
    await context.push(Routes.trainerCreateRoutine);
    if (!mounted) return;
    await _loadTrainerRoutines();
  }

  Future<void> _openRoutineEditor(Map<String, dynamic> routine) async {
    await Globals.sharedPreferences.setBool('isEdit', true);
    await Globals.sharedPreferences.setString('data', json.encode(routine));
    if (!mounted) return;
    await context.push(Routes.trainerCreateRoutine);
    if (!mounted) return;
    await _loadTrainerRoutines();
  }

  Future<void> _confirmDeleteRoutine(Map<String, dynamic> routine) async {
    final routineId = int.tryParse('${routine['routine_yoga_id']}');
    if (routineId == null) return;
    final routineName =
        routine['routine_yoga_name']?.toString() ?? 'this routine';
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete routine'),
        content: Text('Are you sure you want to delete "$routineName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red600,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;
    try {
      await _service.deleteTrainerRoutine(routineId: routineId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Routine deleted')),
      );
      await _loadTrainerRoutines();
      await _loadMembers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete routine: $e')),
      );
    }
  }

  String _displayName(Map<String, dynamic> m) {
    final username = m['username']?.toString().trim() ?? '';
    if (username.isNotEmpty) return username;
    return m['user_id']?.toString() ?? 'Member';
  }

  String _valueOrDash(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  String _metricWithUnit(dynamic value, String unit) {
    if (value == null) return '-';
    final numValue = double.tryParse('$value');
    if (numValue == null) return '-';
    final normalized = (numValue % 1 == 0)
        ? numValue.toInt().toString()
        : numValue.toStringAsFixed(1);
    return unit.isEmpty ? normalized : '$normalized $unit';
  }

  dynamic _pickValue(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map.containsKey(key) && map[key] != null) {
        final value = map[key];
        if (value is String) {
          if (value.trim().isNotEmpty) return value;
          continue;
        }
        return value;
      }
    }
    return null;
  }

  Widget _physicalRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.grey600,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                color: AppColors.black3C4048,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMemberPhysicalDataModal(Map<String, dynamic> member) async {
    final userId = member['user_id']?.toString() ?? '-';
    Map<String, dynamic> merged = Map<String, dynamic>.from(member);
    if (userId != '-') {
      try {
        final detail = await _service.fetchMemberActivity(userId);
        final nestedMember = detail['member'];
        if (nestedMember is Map) {
          merged.addAll(Map<String, dynamic>.from(nestedMember));
        }
      } catch (_) {
        // Keep list data as fallback if detail API fails.
      }
    }
    final name = _displayName(merged);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.teal100,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'M',
                style: const TextStyle(
                  color: AppColors.teal800,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _physicalRow('User ID', userId),
              _physicalRow('Gender',
                  _valueOrDash(_pickValue(merged, ['gender', 'Gender']))),
              _physicalRow(
                  'Age', _valueOrDash(_pickValue(merged, ['age', 'Age']))),
              _physicalRow(
                  'DOB', _valueOrDash(_pickValue(merged, ['dob', 'DOB']))),
              _physicalRow(
                'Height',
                _metricWithUnit(_pickValue(merged, ['height', 'Height']), 'cm'),
              ),
              _physicalRow(
                'Weight',
                _metricWithUnit(_pickValue(merged, ['weight', 'Weight']), 'kg'),
              ),
              _physicalRow(
                'BMI',
                _metricWithUnit(_pickValue(merged, ['bmi', 'BMI']), ''),
              ),
              _physicalRow(
                'BMR',
                _metricWithUnit(_pickValue(merged, ['bmr', 'BMR']), 'kcal'),
              ),
              _physicalRow(
                'Body shape',
                _valueOrDash(_pickValue(merged, ['body_shape', 'bodyShape'])),
              ),
              _physicalRow('Status',
                  _valueOrDash(_pickValue(merged, ['status', 'Status']))),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchPanel() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey200),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _loadMembers(),
              onChanged: (_) {
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 350), () {
                  if (!mounted) return;
                  _loadMembers();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search members by name or email',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppColors.grey100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.primaryColor, width: 1.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(String trainerName) {
    final assigned =
        _members.where((m) => m['selected_routine'] != null).length;
    final active = _members
        .where((m) => (m['status']?.toString().toLowerCase() ?? '') == 'active')
        .length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal600, AppColors.teal800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, $trainerName',
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Manage members, track activity, and assign routines.',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${_members.length} members',
              style: const TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _headerStatChip('Assigned', '$assigned')),
              const SizedBox(width: 8),
              Expanded(child: _headerStatChip('Active', '$active')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStatChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.95),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _gridColumns(double width) {
    if (width >= 1200) return 3;
    if (width >= 760) return 2;
    return 1;
  }

  Widget _buildMemberCard(Map<String, dynamic> m) {
    final routineId = m['selected_routine']?.toString() ?? '-';
    final routineName =
        (m['selected_routine_name']?.toString().trim().isNotEmpty ?? false)
            ? m['selected_routine_name'].toString()
            : (routineId == '-' ? 'Not assigned' : 'Routine #$routineId');
    final userId = m['user_id']?.toString() ?? '-';
    final name = _displayName(m);
    final status = (m['status']?.toString().toLowerCase() ?? '').trim();
    final isActive = status == 'active';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showMemberPhysicalDataModal(m),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.grey200),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.teal100,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'M',
                        style: const TextStyle(
                          color: AppColors.teal800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.black,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.teal50 : AppColors.orange50,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                          color:
                              isActive ? AppColors.teal800 : AppColors.orange,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 16,
                      color: AppColors.grey600,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.perm_identity_rounded,
                      size: 15,
                      color: AppColors.grey600,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        userId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.grey600,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.teal50,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.teal100),
                  ),
                  child: Text(
                    'Routine: $routineName',
                    style: const TextStyle(
                      color: AppColors.teal800,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tap card to view physical details',
                  style: TextStyle(
                    color: AppColors.grey600,
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openAssignRoutineForMember(m),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.assignment_turned_in_rounded,
                        size: 16),
                    label: const Text('Assign routine'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMembersResponsive(double width) {
    final columns = _gridColumns(width);
    if (columns == 1) {
      return Column(
        children: _members
            .map(
              (m) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                child: _buildMemberCard(m),
              ),
            )
            .toList(),
      );
    }
    return GridView.builder(
      itemCount: _members.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: width >= 1200 ? 1.55 : 1.22,
      ),
      itemBuilder: (_, i) => _buildMemberCard(_members[i]),
    );
  }

  Widget _buildHomeTab(double width, String trainerName) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
          width >= 900 ? 24.0 : 12.0, 12, width >= 900 ? 24.0 : 12.0, 24),
      children: [
        _buildHeaderCard(trainerName),
        const SizedBox(height: 12),
        _buildSearchPanel(),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Members',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black3C4048,
                ),
              ),
            ),
            Text(
              '${_members.length} total',
              style: const TextStyle(
                color: AppColors.grey600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: LinearProgressIndicator(
              color: AppColors.primaryColor,
            ),
          ),
        if (_error != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.red50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.red300),
            ),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.red600),
            ),
          ),
        if (!_loading && _members.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.grey200),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.group_off_rounded,
                  size: 40,
                  color: AppColors.grey400,
                ),
                SizedBox(height: 10),
                Text(
                  'No members found',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black3C4048,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Try a different search or pull to refresh.',
                  style: TextStyle(color: AppColors.grey600),
                ),
              ],
            ),
          )
        else
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _buildMembersResponsive(width),
          ),
      ],
    );
  }

  Widget _buildRoutinesTab() {
    if (_loadingRoutines) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }
    if (_trainerRoutines.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.grey200),
          ),
          child: const Text(
            'No routines found. Create routines from member actions.',
            style: TextStyle(color: AppColors.grey600),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.teal700, AppColors.teal600],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.self_improvement_rounded,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Trainer Routines',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_trainerRoutines.length} total routines',
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.92),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _loadTrainerRoutines,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.grey300),
                foregroundColor: AppColors.black3C4048,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _openCreateRoutineFlow,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: AppColors.white,
              ),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Create routine'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...List.generate(_trainerRoutines.length, (i) {
          final r = _trainerRoutines[i];
          final name = r['routine_yoga_name']?.toString() ?? 'Routine';
          final id = r['routine_yoga_id']?.toString() ?? '-';
          final difficulty = r['difficulty_level']?.toString() ?? 'beginner';
          final difficultyLower = difficulty.toLowerCase();
          final Color diffBg = difficultyLower == 'advanced'
              ? AppColors.red50
              : (difficultyLower == 'intermediate'
                  ? AppColors.orange50
                  : AppColors.teal50);
          final Color diffText = difficultyLower == 'advanced'
              ? AppColors.red600
              : (difficultyLower == 'intermediate'
                  ? AppColors.orange
                  : AppColors.teal800);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.grey200),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.035),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.teal50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.self_improvement,
                          color: AppColors.teal800),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Routine ID: $id',
                            style: const TextStyle(
                                color: AppColors.grey600, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: diffBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        difficulty.toUpperCase(),
                        style: TextStyle(
                          color: diffText,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Spacer(),
                    SizedBox(
                      width: 150,
                      child: PopupMenuButton<String>(
                        color: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: (value) async {
                          if (value == 'edit') {
                            await _openRoutineEditor(r);
                          } else if (value == 'delete') {
                            await _confirmDeleteRoutine(r);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit routine'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete routine'),
                          ),
                        ],
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.teal50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.teal100),
                          ),
                          child: const Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.settings_rounded,
                                    size: 16, color: AppColors.teal800),
                                SizedBox(width: 6),
                                Text(
                                  'Manage',
                                  style: TextStyle(
                                    color: AppColors.teal800,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _barRow(String label, int value, int max) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(label, style: const TextStyle(fontSize: 12)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: AppColors.grey200,
                color: AppColors.teal700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  bool _isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _todayYogaCount(Map<String, dynamic> activityPayload) {
    final activity = activityPayload['activity'];
    if (activity is! Map) return 0;
    final list = activity['recent_routine_progress'];
    if (list is! List) return 0;
    final today = DateTime.now();
    int count = 0;
    for (final raw in list) {
      if (raw is! Map) continue;
      final done = DateTime.tryParse(
          '${raw['completed_date'] ?? raw['completed_at'] ?? ''}');
      if (done != null && _isSameDate(done, today)) count++;
    }
    return count;
  }

  int _todaySteps(Map<String, dynamic> activityPayload) {
    final activity = activityPayload['activity'];
    if (activity is! Map) return 0;
    final latest = activity['latest_steps'];
    if (latest is! Map) return 0;
    final date = DateTime.tryParse('${latest['date'] ?? ''}');
    if (date == null || !_isSameDate(date, DateTime.now())) return 0;
    return int.tryParse('${latest['steps'] ?? 0}') ?? 0;
  }

  int _todayGoal(Map<String, dynamic> activityPayload) {
    final activity = activityPayload['activity'];
    if (activity is! Map) return 0;
    final latest = activity['latest_steps'];
    if (latest is! Map) return 0;
    return int.tryParse('${latest['goal'] ?? 0}') ?? 0;
  }

  Widget _buildMemberMonitoringCard(Map<String, dynamic> member) {
    final userId = member['user_id']?.toString() ?? '';
    final name = _displayName(member);
    final payload = _memberActivityByUser[userId] ?? {};
    final yogaToday = _todayYogaCount(payload);
    final stepsToday = _todaySteps(payload);
    final goal = _todayGoal(payload);
    final ratio = goal <= 0 ? 0.0 : (stepsToday / goal).clamp(0.0, 1.0);
    final status = (member['status']?.toString().toLowerCase() ?? '').trim();
    final isActive = status == 'active';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.teal50,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'M',
                  style: const TextStyle(
                    color: AppColors.teal800,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.teal50 : AppColors.orange50,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: isActive ? AppColors.teal800 : AppColors.orange,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.teal50,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$yogaToday yoga today',
                  style: const TextStyle(
                    color: AppColors.teal800,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.directions_walk_rounded,
                size: 15,
                color: AppColors.grey600,
              ),
              const SizedBox(width: 6),
              Text(
                '$stepsToday / ${goal <= 0 ? '-' : goal} steps',
                style: const TextStyle(
                  color: AppColors.black3C4048,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.grey200,
              color: AppColors.teal700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Goal progress: ${(ratio * 100).toStringAsFixed(0)}%',
            style: const TextStyle(
              color: AppColors.grey600,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                final payload = _memberActivityByUser[userId] ?? {};
                _showMemberActivityDetails(member, payload);
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('View details'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMemberActivityDetails(
    Map<String, dynamic> member,
    Map<String, dynamic> payload,
  ) async {
    final activity = (payload['activity'] is Map)
        ? Map<String, dynamic>.from(payload['activity'] as Map)
        : <String, dynamic>{};
    final latestSteps = (activity['latest_steps'] is Map)
        ? Map<String, dynamic>.from(activity['latest_steps'] as Map)
        : <String, dynamic>{};
    final recent = (activity['recent_routine_progress'] is List)
        ? List<Map<String, dynamic>>.from(
            (activity['recent_routine_progress'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e)),
          )
        : <Map<String, dynamic>>[];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Activity - ${_displayName(member)}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.teal50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.teal100),
                ),
                child: const Text(
                  'Step Counter',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.teal800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Steps: ${latestSteps['steps'] ?? 0} / ${latestSteps['goal'] ?? '-'}',
              ),
              Text('Distance: ${latestSteps['distance_km'] ?? '-'} km'),
              Text('Calories: ${latestSteps['calories'] ?? '-'}'),
              Text('Active minutes: ${latestSteps['active_minutes'] ?? '-'}'),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.grey200),
                ),
                child: const Text(
                  'Recent Yoga Activity',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.black3C4048,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (recent.isEmpty)
                const Text('No yoga activity found.')
              else
                ...recent.take(10).map(
                      (r) => Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.grey200),
                        ),
                        child: Text(
                          'Yoga ${r['yoga_id'] ?? '-'}  |  ${r['completion_status'] ?? '-'}  |  ${r['completed_date'] ?? ''}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildMonitoringUserSelector(List<Map<String, dynamic>> members) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: _selectedMonitoringUserId == 'all',
              label: const Text('All users',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              selectedColor: AppColors.teal100,
              onSelected: (_) {
                setState(() => _selectedMonitoringUserId = 'all');
              },
            ),
          ),
          ...members.map((m) {
            final uid = m['user_id']?.toString() ?? '';
            final label = _displayName(m);
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: _selectedMonitoringUserId == uid,
                label: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                selectedColor: AppColors.teal100,
                onSelected: (_) {
                  setState(() => _selectedMonitoringUserId = uid);
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMonitoringTab() {
    final monitoredMembers = _selectedMonitoringUserId == 'all'
        ? _members
        : _members
            .where((m) =>
                (m['user_id']?.toString() ?? '') == _selectedMonitoringUserId)
            .toList();
    final total = _members.length;
    final assigned =
        _members.where((m) => m['selected_routine'] != null).length;
    final unassigned = total - assigned;
    final active = _members
        .where((m) => (m['status']?.toString().toLowerCase() ?? '') == 'active')
        .length;
    final inactive = total - active;
    final maxVal = [assigned, unassigned, active, inactive, 1]
        .reduce((a, b) => a > b ? a : b);
    final totalYogaToday = _members.fold<int>(
      0,
      (sum, m) =>
          sum +
          _todayYogaCount(
              _memberActivityByUser[m['user_id']?.toString() ?? ''] ?? {}),
    );
    final totalStepsToday = _members.fold<int>(
      0,
      (sum, m) =>
          sum +
          _todaySteps(
              _memberActivityByUser[m['user_id']?.toString() ?? ''] ?? {}),
    );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: _metricCard('Members', '$total', Icons.group_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                  'Assigned', '$assigned', Icons.assignment_turned_in_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child:
                  _metricCard('Active', '$active', Icons.trending_up_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                  'Inactive', '$inactive', Icons.pause_circle_outline_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _metricCard('Yoga Today', '$totalYogaToday',
                  Icons.self_improvement_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard('Steps Today', '$totalStepsToday',
                  Icons.directions_walk_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.grey200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Routine Assignment Overview',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _barRow('Assigned', assigned, maxVal),
              _barRow('Unassigned', unassigned, maxVal),
              _barRow('Active', active, maxVal),
              _barRow('Inactive', inactive, maxVal),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.teal50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.teal100),
                ),
                child: const Text(
                  'Member Activity Monitoring',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: AppColors.teal800,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh activity',
              onPressed: _loadMonitoringData,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        if (_loadingMonitoring)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(color: AppColors.primaryColor),
          ),
        if (_monitoringError != null)
          Container(
            margin: const EdgeInsets.only(top: 6, bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.red50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.red300),
            ),
            child: Text(
              _monitoringError!,
              style: const TextStyle(color: AppColors.red600),
            ),
          ),
        _buildMonitoringUserSelector(_members),
        const SizedBox(height: 12),
        if (_selectedMonitoringUserId == 'all') ...[
          const Text(
            'Active Members',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.black3C4048,
            ),
          ),
          const SizedBox(height: 8),
          ...monitoredMembers
              .where((m) =>
                  (m['status']?.toString().toLowerCase() ?? '') == 'active')
              .map(_buildMemberMonitoringCard),
          const SizedBox(height: 8),
          const Text(
            'Inactive Members',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.black3C4048,
            ),
          ),
          const SizedBox(height: 8),
          ...monitoredMembers
              .where((m) =>
                  (m['status']?.toString().toLowerCase() ?? '') != 'active')
              .map(_buildMemberMonitoringCard),
        ] else ...[
          ...monitoredMembers.map(_buildMemberMonitoringCard),
        ],
      ],
    );
  }

  Widget _metricCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal700, size: 20),
          const SizedBox(height: 8),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(title,
              style: const TextStyle(color: AppColors.grey600, fontSize: 12.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trainerName =
        Globals.sharedPreferences.getString('trainer_name') ?? 'Trainer';
    final title = _tabIndex == 0
        ? 'Trainer Home'
        : _tabIndex == 1
            ? 'Routines'
            : 'Monitoring';

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: TrainerPortalAppBar(
        title: title,
        onCheckUpdates: () async {
          if (!mounted) return;
          await AppUpdateService.instance
              .checkOnLaunch(context, forceCheck: true);
        },
        onLogout: _logoutTrainer,
      ),
      body: GlassBottomNavBar.overlay(
        context: context,
        items: _trainerNavItems,
        currentIndex: _tabIndex,
        onTap: (i) async {
          setState(() => _tabIndex = i);
          if (i == 1 && _trainerRoutines.isEmpty) {
            await _loadTrainerRoutines();
          } else if (i == 2 &&
              !_loadingMonitoring &&
              _memberActivityByUser.isEmpty) {
            await _loadMonitoringData();
          }
        },
        child: RefreshIndicator(
          onRefresh: () async {
            await _loadMembers();
            if (_tabIndex == 2) {
              await _loadMonitoringData();
            }
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (_tabIndex == 1) return _buildRoutinesTab();
              if (_tabIndex == 2) return _buildMonitoringTab();
              return _buildHomeTab(constraints.maxWidth, trainerName);
            },
          ),
        ),
      ),
    );
  }
}

const _trainerNavItems = [
  GlassBottomNavItem(
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    label: 'Home',
  ),
  GlassBottomNavItem(
    icon: Icons.self_improvement_outlined,
    activeIcon: Icons.self_improvement_rounded,
    label: 'Routines',
  ),
  GlassBottomNavItem(
    icon: Icons.monitor_heart_outlined,
    activeIcon: Icons.monitor_heart,
    label: 'Monitoring',
  ),
];

class TrainerPortalAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final VoidCallback onCheckUpdates;
  final VoidCallback onLogout;

  const TrainerPortalAppBar({
    super.key,
    required this.title,
    required this.onCheckUpdates,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.brandGradient,
      ),
      child: AppBar(
        backgroundColor: AppColors.transparent,
        elevation: 0,
        foregroundColor: AppColors.white,
        centerTitle: false,
        titleSpacing: 14,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.white,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Member yoga activity',
            onPressed: () => context.push(Routes.orgMemberMonitor),
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
          IconButton(
            tooltip: 'Check updates',
            onPressed: onCheckUpdates,
            icon: const Icon(Icons.system_update_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
