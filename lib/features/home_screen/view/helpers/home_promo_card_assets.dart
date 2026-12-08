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
          ? 'assets/Serene Meditation in Cosmic Light.png'
          : 'assets/white_Serene Meditation in Cosmic Light.png';
}
