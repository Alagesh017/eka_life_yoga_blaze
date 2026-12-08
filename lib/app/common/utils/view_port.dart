

// ignore_for_file: deprecated_member_use

import 'dart:ui';

class SizeConstraints {
  static final pixelRatio = window.devicePixelRatio;

  //Size in physical pixels
  static final physicalScreenSize = window.physicalSize;
  static final physicalWidth = physicalScreenSize.width;
  static final physicalHeight = physicalScreenSize.height;

//Size in logical pixels
  static final logicalScreenSize = window.physicalSize / pixelRatio;
  static final logicalWidth = logicalScreenSize.width;
  static final logicalHeight = logicalScreenSize.height;

//Padding in physical pixels
  static final padding = window.padding;

//Safe area paddings in logical pixels
  static final paddingLeft = window.padding.left / window.devicePixelRatio;
  static final paddingRight = window.padding.right / window.devicePixelRatio;
  static final paddingTop = window.padding.top / window.devicePixelRatio;
  static final paddingBottom = window.padding.bottom / window.devicePixelRatio;

//Safe area in logical pixels
  static final safeWidth = logicalWidth - paddingLeft - paddingRight;
  static final safeHeight = logicalHeight - paddingTop - paddingBottom;

  static bool isSmallWidthDevice = SizeConstraints.logicalWidth <= 360;
  static bool isSmallerWidthDevice = SizeConstraints.logicalWidth < 360;
  static bool isMediumWidthDevice = SizeConstraints.logicalWidth < 430;
}
