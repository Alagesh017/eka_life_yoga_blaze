// ignore_for_file: deprecated_member_use

import 'package:flutter/foundation.dart';
import '../app/common/widgets_lib/app_widgets.dart';

@immutable
class AppMaterialColor extends MaterialStateProperty<Color?>
    with Diagnosticable {
  final Color? primary;
  final Color? disabled;

  AppMaterialColor(this.primary, this.disabled);

  @override
  Color? resolve(Set<MaterialState> states) {
    final isDisabled = states.contains(MaterialState.disabled);
    return isDisabled ? disabled : primary;
  }
}
