import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../drawer/eka_side_drawer.dart';

class EkaPageScaffold extends StatelessWidget {
  const EkaPageScaffold({
    super.key,
    required this.body,
    this.scaffoldKey,
    this.appBar,
    this.drawer,
    this.endDrawer,
    this.floatingActionButton,
    this.extendBodyBehindAppBar = false,
    this.useBrandBackground = false,
  });

  final GlobalKey<ScaffoldState>? scaffoldKey;
  final Widget body;
  final PreferredSizeWidget? appBar;
  final EkaSideDrawer? drawer;
  final Widget? endDrawer;
  final Widget? floatingActionButton;
  final bool extendBodyBehindAppBar;
  final bool useBrandBackground;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    Widget content = body;
    final pageFill =
        brightness == Brightness.dark ? AppColors.black : AppColors.white;
    if (useBrandBackground) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.fullPageGradient(brightness),
        ),
        child: body,
      );
    } else {
      content = ColoredBox(color: pageFill, child: body);
    }

    return Scaffold(
      backgroundColor: pageFill,
      key: scaffoldKey,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      appBar: appBar,
      drawer: drawer,
      endDrawer: endDrawer,
      floatingActionButton: floatingActionButton,
      body: content,
    );
  }
}