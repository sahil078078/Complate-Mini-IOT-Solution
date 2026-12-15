import 'package:get/get.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/network_info.dart';
import '../../core/storage/settings_storage.dart';
import '../../data/providers/iot_api_provider.dart';
import '../../data/repositories/iot_repository.dart';
import '../controllers/app_controller.dart';
import '../controllers/backend_controller.dart';

/// Registers global permanent dependencies at app startup.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final storage = SettingsStorage();
    Get.put<SettingsStorage>(storage, permanent: true);

    final networkInfo = NetworkInfo();
    Get.put<NetworkInfo>(networkInfo, permanent: true);

    final dioClient = DioClient(
      baseUrl: storage.getBackendUrl(),
      networkInfo: networkInfo,
    );
    Get.put<DioClient>(dioClient, permanent: true);

    final apiProvider = IotApiProvider(dioClient);
    Get.put<IotApiProvider>(apiProvider, permanent: true);

    final repository = IotRepository(apiProvider);
    Get.put<IotRepository>(repository, permanent: true);

    Get.put<AppController>(AppController(storage), permanent: true);
    Get.put<BackendController>(
      BackendController(storage, repository),
      permanent: true,
    );
  }
}
