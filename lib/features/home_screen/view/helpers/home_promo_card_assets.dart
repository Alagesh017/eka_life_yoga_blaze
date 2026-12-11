import 'package:flutter/material.dart';

import 'home_screen_theme.dart';

/// Theme-specific background art for home promo cards.
class HomePromoCardAssets {
  HomePromoCardAssets._();

  static String yogaCard(BuildContext context) =>
      HomeScreenTheme.isDark(context)
          ? 'assets/yoga-card.png'
          : 'assets/white_yoga-card.png';

  static String steps(BuildContext context) =>
      HomeScreenTheme.isDark(context)
          ? 'assets/step_background.png'
          : 'assets/white_step_background.png';

  static String meditation(BuildContext context) =>
      HomeScreenTheme.isDark(context)
          ? 'assets/meditation_card_dark.png'
          : 'assets/meditation_card_light.png';

  /// All step + meditation card backgrounds (dark + light).
  static const promoBackgroundAssets = <String>[
    'assets/step_background.png',
    'assets/white_step_background.png',
    'assets/meditation_card_dark.png',
    'assets/meditation_card_light.png',
  ];
}