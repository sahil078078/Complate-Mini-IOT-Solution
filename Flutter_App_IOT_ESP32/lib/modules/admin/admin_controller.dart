import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../app/controllers/backend_controller.dart';
import '../../core/errors/api_exception.dart';
import '../../data/models/admin_device_model.dart';
import '../../data/models/health_status_model.dart';
import '../../data/models/server_info_model.dart';
import '../../data/models/system_status_model.dart';
import '../../data/repositories/iot_repository.dart';
import '../dashboard/dashboard_controller.dart';
import '../devices/device_controller.dart';

/// Controller for the Admin section managing server info, API docs,
/// device registry/tokens, metadata updates (PATCH), and device deletion (DELETE).
class AdminController extends GetxController {
  AdminController({
    required IotRepository repository,
    required BackendController backendController,
  })  : _repository = repository,
        _backendController = backendController;

  final IotRepository _repository;
  final BackendController _backendController;

  final RxBool isLoading = false.obs;
  final RxBool isDocsLoading = false.obs;
  final RxBool isUpdating = false.obs;
  final RxnString deletingDeviceId = RxnString();

  final Rxn<ServerInfoModel> serverInfo = Rxn<ServerInfoModel>();
  final Rxn<HealthStatusModel> healthStatus = Rxn<HealthStatusModel>();
  final Rxn<SystemStatusModel> systemStatus = Rxn<SystemStatusModel>();
  final RxList<AdminDeviceModel> registryDevices = <AdminDeviceModel>[].obs;

  final RxString searchQuery = ''.obs;
  final RxSet<String> revealedTokens = <String>{}.obs;
  final RxnString errorMessage = RxnString();
  final RxnString actionMessage = RxnString();
  final RxBool actionIsError = false.obs;
  final RxString apiDocs = ''.obs;

  CancelToken? _loadCancelToken;
  Worker? _configWorker;

  List<AdminDeviceModel> get filteredRegistry {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return registryDevices.toList();
    return registryDevices.where((d) {
      return d.name.toLowerCase().contains(q) ||
          d.deviceId.toLowerCase().contains(q) ||
          d.location.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    _configWorker = ever<int>(_backendController.configRevision, (_) {
      clearCache();
      loadAdminData();
    });
    loadAdminData();
  }

  void clearCache() {
    _loadCancelToken?.cancel('Admin cache cleared');
    _loadCancelToken = null;
    serverInfo.value = null;
    healthStatus.value = null;
    systemStatus.value = null;
    registryDevices.clear();
    revealedTokens.clear();
    errorMessage.value = null;
    actionMessage.value = null;
    apiDocs.value = '';
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
  }

  bool isTokenRevealed(String deviceId) => revealedTokens.contains(deviceId);

  void toggleRevealToken(String deviceId) {
    if (revealedTokens.contains(deviceId)) {
      revealedTokens.remove(deviceId);
    } else {
      revealedTokens.add(deviceId);
    }
  }

  /// Loads `GET /`, `GET /api/health`, `GET /api/status`, and `GET /api/devices/registry`.
  Future<void> loadAdminData() async {
    _loadCancelToken?.cancel('Replaced by newer admin refresh');
    final cancelToken = CancelToken();
    _loadCancelToken = cancelToken;

    isLoading.value = true;
    errorMessage.value = null;

    try {
      // Public server & health endpoints
      final rootInfo = await _repository.fetchServerInfo(cancelToken: cancelToken);
      if (cancelToken.isCancelled) return;
      serverInfo.value = rootInfo;

      final health = await _repository.checkHealth(cancelToken: cancelToken);
      if (cancelToken.isCancelled) return;
      healthStatus.value = health;
      _backendController.markConnectionHealthyFromData();

      // Admin endpoints
      final registry = await _repository.fetchAdminRegistry(
        cancelToken: cancelToken,
      );
      if (cancelToken.isCancelled) return;
      registryDevices.assignAll(registry);

      final aggStatus = await _repository.fetchSystemStatus(
        cancelToken: cancelToken,
      );
      if (cancelToken.isCancelled) return;
      systemStatus.value = aggStatus;
    } on ApiException catch (e) {
      if (e.isCancelled) return;
      errorMessage.value = e.message;
      if (e.isNetworkError) {
        _backendController.markConnectionError(e.message);
      }
    } catch (e) {
      errorMessage.value = 'Unable to load admin data: $e';
    } finally {
      isLoading.value = false;
    }
  }

  /// Fetches plain-text API documentation from `GET /docs`.
  Future<String?> loadApiDocs() async {
    isDocsLoading.value = true;
    try {
      final docsText = await _repository.fetchApiDocs();
      apiDocs.value = docsText;
      return docsText;
    } on ApiException catch (e) {
      actionIsError.value = true;
      actionMessage.value = e.message;
      return null;
    } catch (e) {
      actionIsError.value = true;
      actionMessage.value = 'Unable to load API docs: $e';
      return null;
    } finally {
      isDocsLoading.value = false;
    }
  }

  /// Updates device `name` and/or `location` via `PATCH /api/devices/:deviceId`.
  Future<bool> updateDeviceMetadata({
    required String deviceId,
    required String name,
    required String location,
  }) async {
    isUpdating.value = true;
    actionMessage.value = null;

    try {
      final updated = await _repository.updateDevice(
        deviceId: deviceId,
        name: name,
        location: location,
      );

      final idx = registryDevices.indexWhere((d) => d.deviceId == deviceId);
      if (idx >= 0) {
        registryDevices[idx] = updated;
      }

      actionIsError.value = false;
      actionMessage.value = 'Updated "${updated.name}" (${updated.deviceId}).';

      await _syncDeviceLists();
      return true;
    } on ApiException catch (e) {
      actionIsError.value = true;
      actionMessage.value = e.message;
      return false;
    } catch (e) {
      actionIsError.value = true;
      actionMessage.value = 'Failed to update device: $e';
      return false;
    } finally {
      isUpdating.value = false;
    }
  }

  /// Permanently removes a device and related runtime data via `DELETE /api/devices/:deviceId`.
  Future<bool> deleteDevice(String deviceId) async {
    deletingDeviceId.value = deviceId;
    actionMessage.value = null;

    try {
      final res = await _repository.deleteDevice(deviceId);
      registryDevices.removeWhere((d) => d.deviceId == deviceId);
      revealedTokens.remove(deviceId);

      actionIsError.value = false;
      actionMessage.value = '${res.message} ($deviceId).';

      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        if (dashboard.selectedDevice.value?.deviceId == deviceId) {
          dashboard.selectedDevice.value = null;
          dashboard.selectedDeviceStatus.value = null;
        }
      }
      await _syncDeviceLists();
      return true;
    } on ApiException catch (e) {
      actionIsError.value = true;
      actionMessage.value = e.message;
      return false;
    } catch (e) {
      actionIsError.value = true;
      actionMessage.value = 'Failed to delete device: $e';
      return false;
    } finally {
      deletingDeviceId.value = null;
    }
  }

  Future<void> _syncDeviceLists() async {
    if (Get.isRegistered<DeviceController>()) {
      await Get.find<DeviceController>().loadDevices();
    }
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().refreshDashboard(silent: true);
    }
    try {
      systemStatus.value = await _repository.fetchSystemStatus();
    } catch (_) {
      // Keep existing summary if aggregate refresh fails transiently.
    }
  }

  @override
  void onClose() {
    _loadCancelToken?.cancel('AdminController disposed');
    _configWorker?.dispose();
    super.onClose();
  }
}
