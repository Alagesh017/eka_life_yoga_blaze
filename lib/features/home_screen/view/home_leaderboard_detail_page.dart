import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import 'helpers/home_leaderboard_display_helper.dart';
import 'helpers/home_screen_theme.dart';

enum HomeLeaderboardKind { yoga, steps }

/// Full ranked list when a home preview card is tapped.
class HomeLeaderboardDetailPage extends StatelessWidget {
  const HomeLeaderboardDetailPage({
    super.key,
    required this.kind,
    required this.title,
    required this.rows,
  });

  final HomeLeaderboardKind kind;
  final String title;
  final List<Map<String, dynamic>> rows;

  String _valueFor(Map<String, dynamic> row) {
    return kind == HomeLeaderboardKind.yoga
        ? HomeLeaderboardDisplayHelper.yogaValueLabel(row)
        : HomeLeaderboardDisplayHelper.stepsValueLabel(row);
  }

  @override
  Widget build(BuildContext context) {
    final sorted = List<Map<String, dynamic>>.from(rows);
    if (kind == HomeLeaderboardKind.yoga) {
      sorted.sort(
        (a, b) => ((b['calories'] as num?) ?? 0)
            .compareTo((a['calories'] as num?) ?? 0),
      );
    } else {
      sorted.sort(
        (a, b) =>
            ((b['steps'] as num?) ?? 0).compareTo((a['steps'] as num?) ?? 0),
      );
    }

    return Scaffold(
      backgroundColor: HomeScreenTheme.pageBackground(context),
      appBar: AppBar(
        title: Text(
          title,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        backgroundColor: HomeScreenTheme.pageBackground(context),
        surfaceTintColor: Colors.transparent,
      ),
      body: sorted.isEmpty
          ? Center(
              child: Text(
                'No rankings for today yet.',
                style: GoogleFonts.poppins(
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: sorted.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, i) {
                final row = sorted[i];
                final rank = (row['rank'] as num?)?.toInt() ?? (i + 1);
                final name = HomeLeaderboardDisplayHelper.shortName(
                  row['userName']?.toString(),
                );
                return Material(
                  color: HomeScreenTheme.cardSurface(context),
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.deepIndigo.withValues(alpha: 0.12),
                      child: Text(
                        '#$rank',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepIndigo,
                        ),
                      ),
                    ),
                    title: Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    trailing: Text(
                      _valueFor(row),
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: HomeScreenTheme.headingText(context),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  static void open({
    required HomeLeaderboardKind kind,
    required String title,
    required List<Map<String, dynamic>> rows,
  }) {
    Get.to(
      () => HomeLeaderboardDetailPage(
        kind: kind,
        title: title,
        rows: rows,
      ),
    );
  }
}