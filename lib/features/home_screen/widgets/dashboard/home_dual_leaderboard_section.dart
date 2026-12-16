import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/org/org_membership_prefs.dart';
import '../../../leaderboard/services/leaderboard_service.dart';
import '../../../leaderboard/services/steps_leaderboard_service.dart';
import '../../view/helpers/home_leaderboard_display_helper.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../view/home_leaderboard_detail_page.dart';
import '../../../step_counter/step_counter_home_bootstrap.dart';

class HomeDualLeaderboardSection extends StatefulWidget {
  const HomeDualLeaderboardSection({super.key});

  @override
  State<HomeDualLeaderboardSection> createState() =>
      _HomeDualLeaderboardSectionState();
}

class _HomeDualLeaderboardSectionState extends State<HomeDualLeaderboardSection> {
  List<Map<String, dynamic>> _yogaRows = const [];
  List<Map<String, dynamic>> _stepRows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String? _currentUserId() {
    final p = Globals.sharedPreferences;
    return p.getString('user_id') ??
        p.getString('userId') ??
        p.getString('email');
  }

  Future<void> _load() async {
    final scope = OrgMembershipPrefs.leaderboardScope;
    final tz = TimezoneUtils.deviceTz();
    final date = TimezoneUtils.localDateString();

    try {
      final yogaFuture =
          Get.find<LeaderboardService>().fetchDailyLeaderboard(
        scope: scope,
        tz: tz,
        date: date,
      );
      await StepCounterHomeBootstrap.ensureSyncedForLeaderboard();
      final stepsResult =
          await Get.find<StepsLeaderboardService>().fetchDailyLeaderboard(
        scope: scope,
        tz: tz,
        date: date,
      );
      final yogaResult = await yogaFuture;
      if (!mounted) return;
      setState(() {
        _yogaRows = yogaResult.rows;
        _stepRows = stepsResult.rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? _meRow(List<Map<String, dynamic>> rows) {
    final uid = _currentUserId();
    if (uid == null || uid.isEmpty) return null;
    for (final r in rows) {
      if (r['userId']?.toString() == uid) return r;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _LeaderboardPreviewCard(
            headerColor: const Color(0xFF1A2B4A),
            icon: Icons.spa_rounded,
            title: 'Yoga Leaderboard',
            rows: _yogaRows,
            me: _meRow(_yogaRows),
            valueLabel: HomeLeaderboardDisplayHelper.yogaValueLabel,
            onTap: () => HomeLeaderboardDetailPage.open(
              kind: HomeLeaderboardKind.yoga,
              title: 'Yoga Leaderboard',
              rows: _yogaRows,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _LeaderboardPreviewCard(
            headerColor: const Color(0xFF3D6B8C),
            icon: Icons.directions_walk_rounded,
            title: 'Step Leaderboard',
            rows: _stepRows,
            me: _meRow(_stepRows),
            valueLabel: HomeLeaderboardDisplayHelper.stepsValueLabel,
            onTap: () => HomeLeaderboardDetailPage.open(
              kind: HomeLeaderboardKind.steps,
              title: 'Step Leaderboard',
              rows: _stepRows,
            ),
          ),
        ),
      ],
    );
  }
}

class _LeaderboardPreviewCard extends StatelessWidget {
  const _LeaderboardPreviewCard({
    required this.headerColor,
    required this.icon,
    required this.title,
    required this.rows,
    required this.me,
    required this.valueLabel,
    required this.onTap,
  });

  final Color headerColor;
  final IconData icon;
  final String title;
  final List<Map<String, dynamic>> rows;
  final Map<String, dynamic>? me;
  final String Function(Map<String, dynamic>) valueLabel;
  final VoidCallback onTap;

  static const _medalColors = [
    Color(0xFFE6B422),
    Color(0xFF9EA8B3),
    Color(0xFFCD7F32),
  ];

  static const _headerHeight = 48.0;

  static double get _cardHeight {
    const row = _RankRow._rowHeight;
    const divider = 1.0;
    return _headerHeight + (row + divider) * 3 + row;
  }

  @override
  Widget build(BuildContext context) {
    final top = rows.take(3).toList();
    final surface = HomeScreenTheme.cardSurface(context);
    final line = HomeScreenTheme.divider(context);
    final meInTop =
        me != null && top.any((r) => r['userId']?.toString() == me!['userId']);

    return SizedBox(
      height: _cardHeight,
      child: Material(
        color: surface,
        elevation: HomeScreenTheme.isDark(context) ? 0 : 1,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Container(
              height: _headerHeight,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: headerColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...List.generate(3, (i) {
                    final row = i < top.length ? top[i] : null;
                    return _RankRow(
                      rank: row != null
                          ? (row['rank'] as num?)?.toInt() ?? (i + 1)
                          : i + 1,
                      medalColor: row != null ? _medalColors[i] : null,
                      name: row != null
                          ? HomeLeaderboardDisplayHelper.shortName(
                              row['userName']?.toString(),
                            )
                          : '—',
                      value: row != null ? valueLabel(row) : '—',
                      lineColor: line,
                      muted: row == null,
                      showDivider: true,
                    );
                  }),
                  if (me != null && !meInTop)
                    _RankRow(
                      rank: (me!['rank'] as num?)?.toInt() ?? 0,
                      name: 'You',
                      value: valueLabel(me!),
                      lineColor: line,
                      emphasized: true,
                      showDivider: false,
                    )
                else
                  const _RankRowSpacer(showDivider: false),
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }
}

/// Empty slot matching [ _RankRow] height when "You" is shown on the other card.
class _RankRowSpacer extends StatelessWidget {
  const _RankRowSpacer({required this.showDivider});

  final bool showDivider;

  static const _rowHeight = 37.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: _rowHeight),
        if (showDivider)
          Divider(height: 1, thickness: 1, color: HomeScreenTheme.divider(context)),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.name,
    required this.value,
    required this.lineColor,
    this.medalColor,
    this.emphasized = false,
    this.muted = false,
    this.showDivider = true,
  });

  final int rank;
  final String name;
  final String value;
  final Color lineColor;
  final Color? medalColor;
  final bool emphasized;
  final bool muted;
  final bool showDivider;

  static const _rowHeight = 37.0;

  @override
  Widget build(BuildContext context) {
    final nameColor = muted
        ? HomeScreenTheme.mutedText(context)
        : HomeScreenTheme.primaryText(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _rowHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: medalColor != null
                      ? Icon(
                          Icons.workspace_premium_rounded,
                          size: 22,
                          color: medalColor,
                        )
                      : Text(
                          emphasized ? '#$rank' : '$rank',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: HomeScreenTheme.mutedText(context),
                          ),
                        ),
                ),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight:
                          emphasized ? FontWeight.w700 : FontWeight.w600,
                      color: nameColor,
                    ),
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: HomeScreenTheme.mutedText(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, thickness: 1, color: lineColor),
      ],
    );
  }
}