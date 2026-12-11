// lib/features/yoga/controllers/yoga_activity_controller.dart
// ignore_for_file: unnecessary_type_check

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../utils/performance_logger.dart';
import '../helpers/sequence_activity_helpers.dart';
import '../service/yoga_activity_service.dart';

class YogaActivityController extends ChangeNotifier {
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  final String userId;
  final YogaActivityService _service;

  // Selection and filters
  String selectedDate;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  // Data and calendar
  final Set<DateTime> highlightDates = {};
  List<Map<String, dynamic>> activities = [];
  bool loading = true;
  bool loadingCalendar = true;

  // Daily summary (Time = hold time)
  int totalKcal = 0;
  int sessions = 0;
  int totalHoldSeconds = 0;

  // Optional trends vs previous day (percent deltas)
  double? trendKcalPct;
  double? trendSessionsPct;
  double? trendHoldPct;

  YogaActivityController({
    required this.userId,
    required YogaActivityService service,
    DateTime? initialDay,
  })  : _service = service,
        selectedDate =
            DateFormat('yyyy-MM-dd').format(initialDay ?? DateTime.now());

  Future<void> initLoad({
    required DateTime firstDay,
    required DateTime lastDay,
    String? tz,
  }) async {
    final String tz0 =
        (tz != null && tz.isNotEmpty) ? tz : TimezoneUtils.deviceTz();
    PerformanceLogger.start('Activity Parallel Load');
    await Future.wait([
      PerformanceLogger.measure('Fetch Highlight Dates',
          () => fetchHighlightDates(start: firstDay, end: lastDay, tz: tz0)),
      PerformanceLogger.measure(
          'Fetch Day Activities', () => fetchDay(tz: tz0)),
    ]);
    PerformanceLogger.end('Activity Parallel Load');
  }

  Future<void> fetchDay({String? tz}) async {
    final String tz0 =
        (tz != null && tz.isNotEmpty) ? tz : TimezoneUtils.deviceTz();
    if (_isDisposed) return;
    loading = true;
    notifyListeners();
    try {
      var list = await _service.fetchDay(
        userId: userId,
        date: selectedDate,
        tz: tz0,
      );

      // If list is empty, treat as no data (404 or no activities)
      if (list.isEmpty) {
        activities = const [];
        totalKcal = 0;
        sessions = 0;
        totalHoldSeconds = 0;
        trendKcalPct = null;
        trendSessionsPct = null;
        trendHoldPct = null;
        // Optionally: set a user-friendly message here
      } else {
        list = list.where(_isVisibleActivitySession).toList(growable: false);

        // Sort by timestamp DESC
        list.sort(
          (a, b) => (TimezoneUtils.parseActivityTimestamp(b) ??
                  DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(TimezoneUtils.parseActivityTimestamp(a) ??
                  DateTime.fromMillisecondsSinceEpoch(0)),
        );

        // Apply time filter if both bounds set
        var filtered = list;
        if (startTime != null && endTime != null) {
          filtered = list.where((activity) {
            final ts = TimezoneUtils.parseActivityTimestamp(
              Map<String, dynamic>.from(activity),
            );
            if (ts == null) return false;
            final t = TimeOfDay(hour: ts.hour, minute: ts.minute);
            return _within(t);
          }).toList();
        }

        activities = filtered;
        _recomputeSummaryFromActivities();

        // Compute trends vs previous date
        await _computeTrends(tz: tz0);
      }
    } catch (e) {
      // Only log non-404 errors
      activities = const [];
      totalKcal = 0;
      sessions = 0;
      totalHoldSeconds = 0;
      trendKcalPct = null;
      trendSessionsPct = null;
      trendHoldPct = null;
    } finally {
      // ignore: control_flow_in_finally
      if (_isDisposed) return;
      loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchHighlightDates({
    required DateTime start,
    required DateTime end,
    String? tz,
    String source = 'timestamps',
    String? yogaName,
  }) async {
    final String tz0 =
        (tz != null && tz.isNotEmpty) ? tz : TimezoneUtils.deviceTz();
    if (_isDisposed) return;
    loadingCalendar = true;
    notifyListeners();
    try {
      final dates = await _service.fetchHighlightDates(
        userId: userId,
        tz: tz0,
        start: start,
        end: end,
        source: source,
        yogaName: yogaName,
      );
      highlightDates
        ..clear()
        ..addAll(dates);
    } catch (_) {
      highlightDates.clear();
    } finally {
      // ignore: control_flow_in_finally
      if (_isDisposed) return;
      loadingCalendar = false;
      notifyListeners();
    }
  }

  void selectDate(DateTime day, {String? tz}) {
    if (_isDisposed) return;
    selectedDate = DateFormat('yyyy-MM-dd').format(day);
    fetchDay(tz: tz);
  }

  void setStart(TimeOfDay? t, {String? tz}) {
    if (_isDisposed) return;
    startTime = t;
    fetchDay(tz: tz);
  }

  void setEnd(TimeOfDay? t, {String? tz}) {
    if (_isDisposed) return;
    endTime = t;
    fetchDay(tz: tz);
  }

  void clearTimeFilter({String? tz}) {
    if (_isDisposed) return;
    startTime = null;
    endTime = null;
    fetchDay(tz: tz);
  }

  // Helpers

  bool _isVisibleActivitySession(Map<String, dynamic> a) {
    if (a['session_started'] == true) return false;
    if (SequenceActivityHelpers.isSequenceSession(a)) return true;
    final status = (a['completion_status'] ?? '').toString().toLowerCase();
    if (status == 'partial' || status == 'completed' || status == 'exceeded') {
      return true;
    }
    final hold = a['holdTime'];
    final acc = a['accuracy'];
    final total = a['totalTime'];
    final holdN = hold is num ? hold.toDouble() : 0.0;
    final accN = acc is num ? acc.toDouble() : 0.0;
    final totalN = total is num ? total.toDouble() : 0.0;
    if (holdN > 0 || accN > 0 || totalN > 1) return true;
    if (a['yoga_id'] != null || (a['yogaName']?.toString().isNotEmpty ?? false)) {
      return totalN >= 0;
    }
    return false;
  }

  bool _within(TimeOfDay a) {
    final v = a.hour * 60 + a.minute;
    final s = startTime!.hour * 60 + startTime!.minute;
    final e = endTime!.hour * 60 + endTime!.minute;
    return s <= e ? (v >= s && v <= e) : (v >= s || v <= e);
  }

  void _recomputeSummaryFromActivities() {
    int kcal = 0, holdSecs = 0;
    for (final m in activities) {
      final c = m['calories'];
      final h = m['holdTime'] ?? m['totalTime'];
      if (c is num) kcal += c.round();
      if (h is num) holdSecs += h.round();
    }
    totalKcal = kcal;
    sessions = activities.length;
    totalHoldSeconds = holdSecs;
  }

  Future<void> _computeTrends({required String tz}) async {
    try {
      final today = DateTime.parse(selectedDate);
      final prev = today.subtract(const Duration(days: 1));
      final prevKey = DateFormat('yyyy-MM-dd').format(prev);

      final prevList = await _service.fetchDay(
        userId: userId,
        date: prevKey,
        tz: tz,
      );

      int prevKcal = 0, prevHold = 0, prevSessions = prevList.length;
      for (final m in prevList) {
        final c = m['calories'];
        final h = m['holdTime'] ?? m['totalTime'];
        if (c is num) prevKcal += c.round();
        if (h is num) prevHold += h.round();
      }

      trendKcalPct = _pctDelta(prevKcal, totalKcal);
      trendSessionsPct = _pctDelta(prevSessions, sessions);
      trendHoldPct = _pctDelta(prevHold, totalHoldSeconds);
    } catch (_) {
      trendKcalPct = null;
      trendSessionsPct = null;
      trendHoldPct = null;
    }
  }

  double? _pctDelta(int oldVal, int newVal) {
    if (oldVal == 0) {
      if (newVal == 0) return 0.0;
      return 100.0;
    }
    return ((newVal - oldVal) / oldVal) * 100.0;
  }
}
