import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../view/helpers/activity_share_metrics_helper.dart';
import '../../view/helpers/home_promo_card_assets.dart';
import '../../view/helpers/home_screen_theme.dart';
import 'home_meditation_promo_card.dart';
import 'home_steps_promo_card.dart';

/// Step counter + meditation promo cards below the yoga card.
class ActivityAccessCardsSection extends StatefulWidget {
  const ActivityAccessCardsSection({super.key, this.edgeInset = true});

  final bool edgeInset;

  @override
  State<ActivityAccessCardsSection> createState() =>
      _ActivityAccessCardsSectionState();
}

class _ActivityAccessCardsSectionState
    extends State<ActivityAccessCardsSection> {
  static const Color _stepsAccent = Color(0xFF00E5FF);
  static const Color _meditationAccent = Color(0xFF9EFF00);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final path in HomePromoCardAssets.promoBackgroundAssets) {
      precacheImage(AssetImage(path), context);
    }
  }

  Widget _sectionLabel(
    BuildContext context, {
    required IconData icon,
    required Color accent,
    required String title,
    double horizontalPad = 16,
  }) {
    final isDark = HomeScreenTheme.isDark(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: HomeScreenTheme.primaryText(context),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = ActivityShareMetricsHelper.readDisplaySteps();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel(
          context,
          icon: Icons.directions_walk_rounded,
          accent: _stepsAccent,
          title: 'Step Counter',
          horizontalPad: widget.edgeInset ? 16.0 : 0.0,
        ),
        HomeStepsPromoCard(stepsToday: steps),
        _sectionLabel(
          context,
          icon: Icons.self_improvement_rounded,
          accent: _meditationAccent,
          title: 'Meditation',
          horizontalPad: widget.edgeInset ? 16.0 : 0.0,
        ),
        const HomeMeditationPromoCard(),
      ],
    );
  }
}