// ignore: depend_on_referenced_packages
import 'package:meta/meta.dart';

@immutable
class LeaderboardEntry {
  final String userId;
  final String userName;
  final String? profileImageUrl;
  final double accuracy;
  final double calories;
  final int rank;

  const LeaderboardEntry({
    required this.userId,
    required this.userName,
    this.profileImageUrl,
    required this.accuracy,
    required this.calories,
    this.rank = 0,
  });

  LeaderboardEntry copyWith({
    String? userId,
    String? userName,
    String? profileImageUrl,
    double? accuracy,
    double? calories,
    int? rank,
  }) {
    return LeaderboardEntry(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      accuracy: accuracy ?? this.accuracy,
      calories: calories ?? this.calories,
      rank: rank ?? this.rank,
    );
  }

  factory LeaderboardEntry.fromSessionData({
    required Map<String, dynamic> userData,
    required Map<String, dynamic> sessionData,
  }) {
    final idStr = (userData['user_id'] as String?)?.trim() ?? '';
    final rawName = (userData['user_name'] as String?)?.trim();
    final fallback = idStr.contains('@') ? idStr.split('@').first : idStr;
    return LeaderboardEntry(
      userId: idStr,
      userName: (rawName == null || rawName.isEmpty) ? fallback : rawName,
      profileImageUrl: userData['profile_image_url'] as String?,
      accuracy: ((sessionData['accuracy'] as num?) ?? 0).toDouble(),
      calories: ((sessionData['calories'] as num?) ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'profileImageUrl': profileImageUrl,
      'accuracy': accuracy,
      'calories': calories,
      'rank': rank,
    };
  }
}
