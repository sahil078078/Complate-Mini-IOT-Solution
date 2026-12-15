import 'package:get/get.dart';

/// Controls the bottom navigation shell (Home, Devices, Admin, Settings).
class MainShellController extends GetxController {
  final RxInt currentIndex = 0.obs;

  void changeTab(int index) {
    if (index >= 0 && index <= 3) {
      currentIndex.value = index;
    }
  }
}
