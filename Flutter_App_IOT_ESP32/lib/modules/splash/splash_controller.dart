import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/controllers/backend_controller.dart';
import '../../app/routes/app_routes.dart';

/// Initializes persisted settings, verifies backend health, and navigates to Home.
class SplashController extends GetxController {
  SplashController({
    required AppController appController,
    required BackendController backendController,
  })  : _appController = appController,
        _backendController = backendController;

  final AppController _appController;
  final BackendController _backendController;

  final RxString statusText = 'Initializing NEXHOME...'.obs;

  @override
  void onReady() {
    super.onReady();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    statusText.value = 'Loading saved configuration...';
    await _backendController.initFromStorage();
    Get.changeThemeMode(_appController.themeMode.value);

    statusText.value = 'Checking backend connectivity...';
    await Future<void>.delayed(const Duration(milliseconds: 550));
    await _backendController.testConnection();

    Get.offAllNamed(AppRoutes.mainShell);
  }
}
