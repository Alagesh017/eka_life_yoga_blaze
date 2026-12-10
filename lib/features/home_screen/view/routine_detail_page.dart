import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import 'helpers/yoga_pose_routine_start_guard.dart';
import '../../yoga/yoga_sequence/yoga_sequence_config.dart';
import '../controller/home_controller.dart';
import '../controller/routinedetail_controller.dart';

/// Routine detail: day strip + today’s yoga list (simple UI, Educer logic).
class RoutineDetailPage extends StatefulWidget {
  const RoutineDetailPage({
    super.key,
    required this.routineId,
    required this.routineName,
    this.initialDayKey,
  });

  final int routineId;
  final String routineName;
  final String? initialDayKey;

  @override
  State<RoutineDetailPage> createState() => _RoutineDetailPageState();
}

class _RoutineDetailPageState extends State<RoutineDetailPage> {
  late final RoutineDetailController _detail;
  late String? _dayKey;
  final _home = HomeController.to;

  @override
  void initState() {
    super.initState();
    _dayKey = widget.initialDayKey;
    final uid = _home.userId;
    _detail = Get.put(
      RoutineDetailController(
        widget.routineId,
        selectedDayKey: _dayKey,
        userId: uid.isNotEmpty ? uid : null,
      ),
      tag: 'routine_${widget.routineId}_${_dayKey ?? 'all'}',
    );
  }

  void _onDaySelected(int isoWeekday) {
    _home.selectDay(isoWeekday);
    final key = _home.dayKeyFromIsoWithSchedule(isoWeekday);
    setState(() => _dayKey = key);
    Get.delete<RoutineDetailController>(
      tag: 'routine_${widget.routineId}_${_dayKey ?? 'all'}',
    );
    final uid = _home.userId;
    final ctrl = Get.put(
      RoutineDetailController(
        widget.routineId,
        selectedDayKey: key,
        userId: uid.isNotEmpty ? uid : null,
      ),
      tag: 'routine_${widget.routineId}_${key ?? 'all'}',
    );
    ctrl.fetchRoutineData(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routineName),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 52,
            child: Obx(() {
              final days = _home.preferredDays;
              final selected = _home.selectedDay.value;
              if (days.isEmpty) {
                return const Center(child: Text('No practice days in profile'));
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount: days.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final d = days[i];
                  final id = d['id'] is int
                      ? d['id'] as int
                      : int.tryParse('${d['id']}') ?? 0;
                  final label = (d['short_name'] ?? d['day_name'] ?? 'Day')
                      .toString();
                  final isSel = id == selected;
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSel,
                    onSelected: (_) => _onDaySelected(id),
                  );
                },
              );
            }),
          ),
          Expanded(
            child: Obx(() {
              if (_detail.isLoading.value && _detail.yogaNames.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (_detail.errorMessage.isNotEmpty) {
                return Center(child: Text(_detail.errorMessage.value));
              }
              final items = _detail.yogaNames;
              if (items.isEmpty) {
                return const Center(
                  child: Text('No yoga poses scheduled for this day'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final y = items[i];
                  final name = (y['yoga_name'] ?? 'Yoga').toString();
                  final sets = y['sets'] ?? 1;
                  final seconds = y['seconds'] ?? 0;
                  final yogaId = y['yoga_id'] as int?;
                  return ListTile(
                    title: Text(name),
                    subtitle: Text('Sets: $sets · Hold: ${seconds}s'),
                    trailing: const Icon(Icons.videocam_outlined),
                    onTap: () => _startYoga(context, name, yogaId, sets, seconds, i),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _startYoga(
    BuildContext context,
    String title,
    int? yogaId,
    Object? sets,
    Object? seconds,
    int index,
  ) async {
    final allNames = _detail.allYogaNames;
    final detail = yogaId != null ? _detail.yogaDetails[yogaId] : null;
    final met = (detail?['met'] ?? detail?['met_value'] ?? 3.0) as num;
    final img = (detail?['image_path'] ?? detail?['imagePath'] ?? '').toString();

    final setCount = sets is int ? sets : int.tryParse('$sets') ?? 1;
    final holdSeconds =
        seconds is int ? seconds : int.tryParse('$seconds') ?? 20;
    final allowed = await YogaPoseRoutineStartGuard.ensureCanStart(
      context: context,
      routineId: widget.routineId,
      scheduledPose: YogaPoseRoutineStartGuard.scheduledPoseFromDetail(
        yogaId: yogaId,
        sets: setCount,
        seconds: holdSeconds,
        yogaName: title,
        yogaCodeId: yogaId,
      ),
    );
    if (!allowed || !context.mounted) return;

    await launchYogaCamera(
      YogaExerciseLaunchArgs(
        title: title,
        imgPath: img.isNotEmpty ? img : 'assets/images/yoga_placeholder.png',
        metValue: met.toDouble(),
        allYogaNames: allNames,
        routineId: widget.routineId,
        yogaId: yogaId,
        yogaCodeId: yogaId,
        sets: sets is int ? sets : int.tryParse('$sets'),
        seconds: seconds is int ? seconds : int.tryParse('$seconds'),
        initialYogaIndex: index,
        sequenceConfig: YogaSequenceConfig(
          isSequence: allNames.length > 1,
        ),
      ),
      context,
    );
    await _detail.fetchRoutineData(forceRefresh: true);
  }
}