import 'package:flutter/material.dart';

class AppRectangleBorder extends RoundedRectangleBorder {
  const AppRectangleBorder.withRadius(BorderRadius borderRadius)
      : super(borderRadius: borderRadius);

  static const AppRectangleBorder basic = AppRectangleBorder.withRadius(
    BorderRadius.all(basicRadius),
  );

  static const AppRectangleBorder mediumRounded = AppRectangleBorder.withRadius(
    BorderRadius.all(mediumRoundedRadius),
  );

  static const AppRectangleBorder mediumRoundedBottom =
      AppRectangleBorder.withRadius(
    BorderRadius.only(
      topRight: basicRadius,
      topLeft: basicRadius,
      bottomLeft: mediumRoundedRadius,
      bottomRight: mediumRoundedRadius,
    ),
  );

  static const AppRectangleBorder mediumRoundedTop =
      AppRectangleBorder.withRadius(
    BorderRadius.only(
      topRight: mediumRoundedRadius,
      topLeft: mediumRoundedRadius,
      bottomLeft: basicRadius,
      bottomRight: basicRadius,
    ),
  );

  static const AppRectangleBorder veryRounded = AppRectangleBorder.withRadius(
    BorderRadius.all(veryRoundedRadius),
  );

  static const Radius basicRadius = Radius.circular(1);
  static const Radius mediumRoundedRadius = Radius.circular(10);
  static const Radius veryRoundedRadius = Radius.circular(25);
}
