import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_promo_card_assets.dart';
import '../../view/helpers/home_screen_theme.dart';

/// Full-bleed promo art for step / meditation cards (4 theme assets).
class HomePromoCardBackground extends StatelessWidget {
  const HomePromoCardBackground.steps({super.key}) : _kind = _Kind.steps;

  const HomePromoCardBackground.meditation({super.key})
      : _kind = _Kind.meditation;

  final _Kind _kind;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final asset = _kind == _Kind.steps
        ? HomePromoCardAssets.steps(context)
        : HomePromoCardAssets.meditation(context);

    final alignment = switch (_kind) {
      _Kind.steps =>
        isDark ? Alignment.centerLeft : const Alignment(-0.2, 0),
      _Kind.meditation =>
        isDark ? Alignment.centerRight : const Alignment(0.75, 0),
    };

    return SizedBox.expand(
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: alignment,
        gaplessPlayback: true,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => ColoredBox(
          color: isDark ? const Color(0xFF0A1628) : AppColors.grey100,
        ),
      ),
    );
  }
}

enum _Kind { steps, meditation }