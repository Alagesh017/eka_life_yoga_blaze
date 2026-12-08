import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../helpers/custom_routine_theme.dart';

/// Legacy theme tokens — use [CustomRoutineTheme] with [BuildContext] in builds.
@Deprecated('Use CustomRoutineTheme.primaryTeal(context)')
Color primaryTealOf(BuildContext context) =>
    CustomRoutineTheme.primaryTeal(context);

@Deprecated('Use CustomRoutineTheme.pageBackground(context)')
Color pageBgOf(BuildContext context) =>
    CustomRoutineTheme.pageBackground(context);

@Deprecated('Use CustomRoutineTheme.headingText(context)')
Color textHeadingOf(BuildContext context) =>
    CustomRoutineTheme.headingText(context);

@Deprecated('Use CustomRoutineTheme.bodyText(context)')
Color textBodyOf(BuildContext context) =>
    CustomRoutineTheme.bodyText(context);

const Color accentTealLight = AppColors.teal100;
const Color accentGold = AppColors.orangeGold;

/// Fallback for const widgets / controllers without context.
const Color primaryTeal = AppColors.primaryColor;
