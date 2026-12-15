import 'package:get/get.dart';
import '../../core/storage/settings_storage.dart';
import '../../data/repositories/iot_repository.dart';
import '../../modules/about/about_view.dart';
import '../../modules/admin/admin_controller.dart';
import '../../modules/dashboard/dashboard_controller.dart';
import '../../modules/device_details/device_detail_controller.dart';
import '../../modules/device_details/device_detail_view.dart';
import '../../modules/devices/device_controller.dart';
import '../../modules/devices/register_device_view.dart';
import '../../modules/main_shell/main_shell_controller.dart';
import '../../modules/main_shell/main_shell_view.dart';
import '../../modules/settings/settings_controller.dart';
import '../../modules/splash/splash_controller.dart';
import '../../modules/splash/splash_view.dart';
import '../controllers/app_controller.dart';
import '../controllers/backend_controller.dart';
import 'app_routes.dart';

/// GetX route definitions and per-route dependency bindings.
abstract final class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<SplashController>(
          () => SplashController(
            appController: Get.find<AppController>(),
            backendController: Get.find<BackendController>(),
          ),
        );
      }),
    ),
    GetPage(
      name: AppRoutes.mainShell,
      page: () => const MainShellView(),
      binding: BindingsBuilder(() {
        Get.put<MainShellController>(MainShellController());
        Get.put<DashboardController>(
          DashboardController(
            repository: Get.find<IotRepository>(),
            storage: Get.find<SettingsStorage>(),
            backendController: Get.find<BackendController>(),
            appController: Get.find<AppController>(),
          ),
        );
        Get.put<DeviceController>(
          DeviceController(
            repository: Get.find<IotRepository>(),
            backendController: Get.find<BackendController>(),
          ),
        );
        Get.put<AdminController>(
          AdminController(
            repository: Get.find<IotRepository>(),
            backendController: Get.find<BackendController>(),
          ),
        );
        Get.put<SettingsController>(
          SettingsController(
            appController: Get.find<AppController>(),
            backendController: Get.find<BackendController>(),
          ),
        );
      }),
    ),
    GetPage(
      name: AppRoutes.deviceDetails,
      page: () => const DeviceDetailView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<DeviceDetailController>(
          () => DeviceDetailController(repository: Get.find<IotRepository>()),
        );
      }),
    ),
    GetPage(
      name: AppRoutes.registerDevice,
      page: () => const RegisterDeviceView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<DeviceController>()) {
          Get.lazyPut<DeviceController>(
            () => DeviceController(
              repository: Get.find<IotRepository>(),
              backendController: Get.find<BackendController>(),
            ),
          );
        }
      }),
    ),
    GetPage(
      name: AppRoutes.about,
      page: () => const AboutView(),
    ),
  ];
}
