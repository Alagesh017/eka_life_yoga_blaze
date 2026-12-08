import 'package:get/get.dart';

/// Placeholder until home feature controllers are ported.
class ShellController extends GetxController {
  final RxInt selectedTab = 0.obs;

  void selectTab(int index) => selectedTab.value = index;
}