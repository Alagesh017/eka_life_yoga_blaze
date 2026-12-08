class MeditationSession {
  final String id;
  final String meditationType;
  final String meditationTitle;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final int completedCycles;
  final Map<String, dynamic> sessionData;

  MeditationSession({
    required this.id,
    required this.meditationType,
    required this.meditationTitle,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.completedCycles,
    required this.sessionData,
  });

  factory MeditationSession.fromJson(Map<String, dynamic> json) {
    final startRaw =
        json['startTime'] ?? json['start_time'] ?? DateTime.now().toIso8601String();
    final endRaw =
        json['endTime'] ?? json['end_time'] ?? startRaw;
    final duration = json['durationSeconds'] ?? json['duration_seconds'] ?? 0;
    final cycles = json['completedCycles'] ?? json['completed_cycles'] ?? 0;
    final sessionDataRaw = json['sessionData'] ?? json['session_data'];
    return MeditationSession(
      id: '${json['id'] ?? ''}',
      meditationType:
          '${json['meditationType'] ?? json['meditation_type'] ?? json['type'] ?? 'General'}',
      meditationTitle:
          '${json['meditationTitle'] ?? json['meditation_title'] ?? json['title'] ?? 'Meditation'}',
      startTime: DateTime.parse(startRaw.toString()),
      endTime: DateTime.parse(endRaw.toString()),
      durationSeconds: duration is num ? duration.toInt() : 0,
      completedCycles: cycles is num ? cycles.toInt() : 0,
      sessionData: sessionDataRaw is Map
          ? Map<String, dynamic>.from(sessionDataRaw)
          : <String, dynamic>{},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'meditationType': meditationType,
      'meditationTitle': meditationTitle,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'durationSeconds': durationSeconds,
      'completedCycles': completedCycles,
      'sessionData': sessionData,
    };
  }

  MeditationSession copyWith({
    String? id,
    String? meditationType,
    String? meditationTitle,
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    int? completedCycles,
    Map<String, dynamic>? sessionData,
  }) {
    return MeditationSession(
      id: id ?? this.id,
      meditationType: meditationType ?? this.meditationType,
      meditationTitle: meditationTitle ?? this.meditationTitle,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      completedCycles: completedCycles ?? this.completedCycles,
      sessionData: sessionData ?? this.sessionData,
    );
  }

  String get dateKey =>
      '${startTime.year}-${startTime.month.toString().padLeft(2, '0')}-${startTime.day.toString().padLeft(2, '0')}';

  Duration get duration => Duration(seconds: durationSeconds);

  bool get isCompleted => durationSeconds > 0;
}

class MeditationDayData {
  final String date;
  final List<MeditationSession> sessions;
  final int totalDurationSeconds;
  final int totalSessions;

  MeditationDayData({
    required this.date,
    required this.sessions,
    required this.totalDurationSeconds,
    required this.totalSessions,
  });

  factory MeditationDayData.fromJson(Map<String, dynamic> json) {
    return MeditationDayData(
      date: json['date'] as String,
      sessions: (json['sessions'] as List)
          .map((session) =>
              MeditationSession.fromJson(session as Map<String, dynamic>))
          .toList(),
      totalDurationSeconds: json['totalDurationSeconds'] as int,
      totalSessions: json['totalSessions'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'sessions': sessions.map((session) => session.toJson()).toList(),
      'totalDurationSeconds': totalDurationSeconds,
      'totalSessions': totalSessions,
    };
  }

  Duration get totalDuration => Duration(seconds: totalDurationSeconds);

  double get averageSessionDuration =>
      totalSessions > 0 ? totalDurationSeconds / totalSessions : 0;

  MeditationDayData copyWith({
    String? date,
    List<MeditationSession>? sessions,
    int? totalDurationSeconds,
    int? totalSessions,
  }) {
    return MeditationDayData(
      date: date ?? this.date,
      sessions: sessions ?? this.sessions,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      totalSessions: totalSessions ?? this.totalSessions,
    );
  }
}

class MeditationWeeklyStats {
  final DateTime weekStart;
  final DateTime weekEnd;
  final int totalSessions;
  final int totalDurationSeconds;
  final Map<String, int> sessionsByType;
  final List<MeditationDayData> dailyData;

  MeditationWeeklyStats({
    required this.weekStart,
    required this.weekEnd,
    required this.totalSessions,
    required this.totalDurationSeconds,
    required this.sessionsByType,
    required this.dailyData,
  });

  Duration get totalDuration => Duration(seconds: totalDurationSeconds);

  double get averageDailySessions =>
      dailyData.isNotEmpty ? totalSessions / dailyData.length : 0;

  double get averageDailyDuration =>
      dailyData.isNotEmpty ? totalDurationSeconds / dailyData.length : 0;
}
