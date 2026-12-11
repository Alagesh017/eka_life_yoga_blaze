import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/leaderboard_controller.dart';
import 'player_list_item.dart';

class CurrentUserBanner extends StatelessWidget {
  final LeaderboardController controller;

  const CurrentUserBanner({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final currentUserData = controller.leaderboardData
        .firstWhereOrNull((p) => p['userId'] == controller.currentUserId.value);
    if (currentUserData == null || (currentUserData['rank'] as int) <= 3) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: PlayerListItem(
            player: currentUserData,
            isCurrentUser: true,
            baseTextSize:
                (MediaQuery.of(context).size.width * 0.04).clamp(15.0, 17.0),
          ),
        ),
      ),
    );
  }
}
