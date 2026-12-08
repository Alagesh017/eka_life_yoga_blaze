import 'package:flutter/material.dart';

import '../widgets_lib/shared_widgets/feature_safe_body.dart';

/// System navigation / home-indicator inset below sheet content.
double sheetBottomInset(BuildContext context) {
  return MediaQuery.viewPaddingOf(context).bottom;
}

/// Height for a tall bottom sheet, keeping content above the system nav bar.
double tallBottomSheetHeight(BuildContext context, {double fraction = 0.92}) {
  final size = MediaQuery.sizeOf(context);
  return size.height * fraction - sheetBottomInset(context);
}

/// Modal bottom sheet. Use [BottomSheetSafeBody] in [builder] for bottom inset only.
Future<T?> showAppModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useSafeArea = false,
  bool useRootNavigator = true,
  Color? backgroundColor,
  Color? barrierColor,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  bool? showDragHandle,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
  Offset? anchorPoint,
}) {
  // Guard against stale / unmounted contexts that cause
  // "Null check operator used on a null value" inside showModalBottomSheet.
  if (!context.mounted) return Future<T?>.value();
  try {
    Navigator.of(context, rootNavigator: useRootNavigator);
  } catch (_) {
    return Future<T?>.value();
  }

  return showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: AnimationStyle.noAnimation,
    builder: builder,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    backgroundColor: backgroundColor,
    barrierColor: barrierColor,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    showDragHandle: showDragHandle,
    routeSettings: routeSettings,
    transitionAnimationController: transitionAnimationController,
    anchorPoint: anchorPoint,
  );
}

/// Bottom home-indicator inset only (no extra shell / nav padding).
class BottomSheetSafeBody extends StatelessWidget {
  const BottomSheetSafeBody({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) => FeatureSafeBody(child: child);
}
