import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../app/controllers/backend_controller.dart';
import '../../core/errors/api_exception.dart';
import '../../data/models/device_model.dart';
import '../../data/models/registered_device_response_model.dart';
import '../../data/repositories/iot_repository.dart';
import '../admin/admin_controller.dart';
import '../dashboard/dashboard_controller.dart';

/// Manages the registered device inventory, search filtering, and device registration.
class DeviceController extends GetxController {
  DeviceController({
    required IotRepository repository,
    required BackendController backendController,
  })  : _repository = repository,
        _backendController = backendController;

  final IotRepository _repository;
  final BackendController _backendController;

  final RxBool isLoading = false.obs;
  final RxBool isRegistering = false.obs;
  final RxList<DeviceModel> devices = <DeviceModel>[].obs;
  final RxString searchQuery = ''.obs;
  final RxnString errorMessage = RxnString();
  final RxnString registrationError = RxnString();

  CancelToken? _listCancelToken;
  Worker? _configWorker;

  List<DeviceModel> get filteredDevices {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return devices.toList();
    return devices.where((d) {
      return d.name.toLowerCase().contains(query) ||
          d.deviceId.toLowerCase().contains(query) ||
          d.location.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    _configWorker = ever<int>(_backendController.configRevision, (_) {
      clearCache();
      loadDevices();
    });
    loadDevices();
  }

  void clearCache() {
    _listCancelToken?.cancel('Device cache cleared');
    _listCancelToken = null;
    devices.clear();
    errorMessage.value = null;
    registrationError.value = null;
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
  }

  Future<void> loadDevices() async {
    _listCancelToken?.cancel('Replaced by newer device list request');
    final cancelToken = CancelToken();
    _listCancelToken = cancelToken;

    isLoading.value = true;
    errorMessage.value = null;

    try {
      final result = await _repository.fetchDevices(cancelToken: cancelToken);
      if (cancelToken.isCancelled) return;
      devices.assignAll(result);
      _backendController.markConnectionHealthyFromData();
    } on ApiException catch (e) {
      if (e.isCancelled) return;
      errorMessage.value = e.message;
      if (e.isNetworkError) {
        _backendController.markConnectionError(e.message);
      }
    } catch (e) {
      errorMessage.value = 'Unable to load devices: $e';
    } finally {
      isLoading.value = false;
    }
  }

  /// Registers a new ESP32 device via `POST /api/devices`.
  ///
  /// When [deviceId] is empty or omitted, the backend auto-generates one.
  /// The returned token is returned only to the caller for one-time reveal/copy
  /// and is intentionally never persisted or logged.
  Future<RegisteredDeviceResponseModel?> registerDevice({
    String? deviceId,
    required String name,
    String location = '',
  }) async {
    isRegistering.value = true;
    registrationError.value = null;

    try {
      final created = await _repository.registerDevice(
        deviceId: deviceId,
        name: name,
        location: location,
      );
      await loadDevices();
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().refreshDashboard(silent: true);
      }
      if (Get.isRegistered<AdminController>()) {
        await Get.find<AdminController>().loadAdminData();
      }
      return created;
    } on ApiException catch (e) {
      registrationError.value = e.message;
      return null;
    } catch (e) {
      registrationError.value = 'Unexpected registration error: $e';
      return null;
    } finally {
      isRegistering.value = false;
    }
  }

  @override
  void onClose() {
    _listCancelToken?.cancel('DeviceController disposed');
    _configWorker?.dispose();
    super.onClose();
  }
}
