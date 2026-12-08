// ignore_for_file: use_build_context_synchronously, library_private_types_in_public_api

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../app/core/api_end_points/uri_constants.dart';
import '../../app/core/http_client_interface/models/request_object.dart';
import '../../app/core/http_client_interface/request_from_uri.dart';
import 'package:intl/intl.dart';
import '../../app/common/utils/timezone_utils.dart';
import '../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../app/core/config/globals.dart';
import '../../styles/themes/app_colors.dart';
import '../../widgets/drawer/teal_app_bar.dart';
import '../../widgets/app_loader/app_loading_overlay.dart';
import 'widgets/yoga_loader_scenario.dart';

class StandaloneYogaActivityPage extends StatelessWidget {
  StandaloneYogaActivityPage({super.key});

  final _StandaloneYogaActivityController c =
      Get.put(_StandaloneYogaActivityController());

  Future<void> _selectTimeRange(BuildContext context, bool isStart) async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: isStart
          ? c.startTime.value ?? TimeOfDay.now()
          : c.endTime.value ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      if (isStart) {
        c.startTime.value = pickedTime;
      } else {
        c.endTime.value = pickedTime;
      }
      await c.fetchYogaData(context);
    }
  }

  Widget _buildStatColumn(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppColors.grey400, size: 24),
        const SizedBox(height: 4),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.black60)),
        Text(label,
            style: GoogleFonts.poppins(fontSize: 8, color: AppColors.grey600)),
      ],
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    final DateTime timestamp =
        TimezoneUtils.parseActivityTimestamp(
              Map<String, dynamic>.from(activity),
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0);
    const primaryColor = AppColors.teal700;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 80,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      DateFormat('hh:mm').format(timestamp),
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey600),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('a').format(timestamp),
                      style: GoogleFonts.poppins(
                          color: AppColors.green500, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 20,
                  width: 20,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.white,
                      border: Border.all(color: primaryColor, width: 2)),
                  child: const Center(
                      child: Icon(Icons.self_improvement,
                          size: 14, color: primaryColor)),
                ),
                Expanded(
                  child: Container(
                      width: 2, color: primaryColor.withValues(alpha: 0.3)),
                )
              ],
            ),
          ),
          Expanded(
            child: Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 4,
              shadowColor: AppColors.black.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity["yogaName"] ?? "Unknown Yoga",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const Divider(height: 20, thickness: 0.5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: _buildStatColumn(
                              Icons.local_fire_department_outlined,
                              "${(activity["calories"] ?? 0).toStringAsFixed(1)}",
                              "kcal"),
                        ),
                        Expanded(
                          child: _buildStatColumn(
                              Icons.hourglass_bottom_outlined,
                              "${activity["totalTime"] ?? 0}s",
                              "Total Time"),
                        ),
                        Expanded(
                          child: _buildStatColumn(Icons.timer_outlined,
                              "${activity["holdTime"] ?? 0}s", "Hold Time"),
                        ),
                        Expanded(
                          child: _buildStatColumn(Icons.task_alt_outlined,
                              "${activity["accuracy"] ?? 0}%", "Accuracy"),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: c.activities.length,
      itemBuilder: (context, index) {
        final activity = c.activities[index];
        return _buildActivityCard(activity);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.self_improvement,
              size: 80, color: AppColors.grey300),
          const SizedBox(height: 20),
          Text(
            "No Activities Found",
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.grey600),
          ),
          const SizedBox(height: 8),
          Text(
            "Select a different date or\nclear the time filter to see your logs.",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 14, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel(BuildContext context, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ]),
      child: Column(
        children: [
          InkWell(
            onTap: () async {
              final DateTime? pickedDate = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (pickedDate != null) {
                c.selectedDate.value = DateFormat("yyyy-MM-dd").format(pickedDate);
                await c.fetchYogaData(context);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today_outlined,
                      color: primaryColor, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    DateFormat("MMMM dd, yyyy")
                        .format(DateTime.parse(c.selectedDate.value)),
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: primaryColor),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ActionChip(
                  avatar: const Icon(Icons.watch_later_outlined, size: 18),
                  label: Text("From: ${c.startTime.value?.format(context) ?? '--:--'}"),
                  onPressed: () => _selectTimeRange(context, true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ActionChip(
                  avatar: const Icon(Icons.watch_later, size: 18),
                  label: Text("To: ${c.endTime.value?.format(context) ?? '--:--'}"),
                  onPressed: () => _selectTimeRange(context, false),
                ),
              ),
              if (c.startTime.value != null || c.endTime.value != null)
                IconButton(
                  icon: const Icon(Icons.clear, color: AppColors.redAccent),
                  onPressed: () async {
                    c.startTime.value = null;
                    c.endTime.value = null;
                    await c.fetchYogaData(context);
                  },
                  tooltip: "Clear time filter",
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = AppColors.tealMid;
    return Obx(
      () => Scaffold(
        appBar: buildTealAppBar(
          context: context,
          title: 'My Yoga Activity',
          onRefresh: () async => c.fetchYogaData(context),
        ),
        body: c.isLoading.value
            ? AppFullScreenLoader(
                message: YogaLoaderScenario.activityHistory.headline,
                statusLines: YogaLoaderScenario.activityHistory.statusLines,
              )
            : Column(
                children: [
                  _buildFilterPanel(context, primaryColor),
                  Expanded(
                    child: c.activities.isEmpty
                        ? _buildEmptyState()
                        : _buildActivityList(),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StandaloneYogaActivityController extends GetxController {
  final RxString selectedDate =
      DateFormat("yyyy-MM-dd").format(DateTime.now()).obs;
  final Rxn<TimeOfDay> startTime = Rxn<TimeOfDay>();
  final Rxn<TimeOfDay> endTime = Rxn<TimeOfDay>();
  final RxList<Map<String, dynamic>> activities = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchYogaData(null);
  }

  bool _isTimeWithinRange(TimeOfDay activityTime) {
    if (startTime.value == null || endTime.value == null) return true;
    int activityMinutes = activityTime.hour * 60 + activityTime.minute;
    int startMinutes = startTime.value!.hour * 60 + startTime.value!.minute;
    int endMinutes = endTime.value!.hour * 60 + endTime.value!.minute;
    return activityMinutes >= startMinutes && activityMinutes <= endMinutes;
  }

  Future<void> fetchYogaData(BuildContext? context) async {
    isLoading.value = true;
    try {
      String? userId = Globals.sharedPreferences.getString('user_id');

      if (userId == null) {
        isLoading.value = false;
        activities.clear();
        if (context != null) {
          FlashSnackbar.show(
            context,
            message: 'User ID not found. Please log in again.',
            messageType: MessageType.error,
          );
        }
        return;
      }

      final decodedData = await resolveApiClient().get(
        RequestObject(
          uri: URIConstants.yogadataUser(userId),
          timeout: const Duration(seconds: 10),
        ),
        protected: true,
      );

      if (decodedData is Map<String, dynamic> &&
          decodedData.containsKey('yoga_metadata')) {
          final metadata = decodedData["yoga_metadata"];
          List<Map<String, dynamic>> allActivities =
              metadata[selectedDate.value] != null
                  ? List<Map<String, dynamic>>.from(metadata[selectedDate.value])
                  : [];

          if (startTime.value != null && endTime.value != null) {
            allActivities = allActivities.where((activity) {
              final timestamp = TimezoneUtils.parseActivityTimestamp(
                Map<String, dynamic>.from(activity),
              );
              if (timestamp == null) return false;
              TimeOfDay activityTime =
                  TimeOfDay(hour: timestamp.hour, minute: timestamp.minute);
              return _isTimeWithinRange(activityTime);
            }).toList();
          }

          activities.assignAll(allActivities);
      }
    } catch (e) {
      if (context != null) {
        FlashSnackbar.show(
          context,
          message: 'Something went wrong. Please try again.',
          messageType: MessageType.error,
        );
      }
    } finally {
      isLoading.value = false;
    }
  }
}
