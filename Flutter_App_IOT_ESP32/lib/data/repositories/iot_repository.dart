import 'package:dio/dio.dart';
import '../models/admin_device_model.dart';
import '../models/command_model.dart';
import '../models/delete_device_response_model.dart';
import '../models/device_model.dart';
import '../models/health_status_model.dart';
import '../models/registered_device_response_model.dart';
import '../models/server_info_model.dart';
import '../models/system_status_model.dart';
import '../providers/iot_api_provider.dart';

/// Clean Architecture repository abstracting IoT backend operations.
class IotRepository {
  IotRepository(this._apiProvider);

  final IotApiProvider _apiProvider;

  String get currentBaseUrl => _apiProvider.currentBaseUrl;
  bool get hasAdminKey => _apiProvider.hasAdminKey;

  void updateConnectionConfig({
    required String baseUrl,
    String? adminApiKey,
  }) {
    _apiProvider.reconfigureClient(
      baseUrl: baseUrl,
      adminApiKey: adminApiKey,
    );
  }

  Future<ServerInfoModel> fetchServerInfo({CancelToken? cancelToken}) {
    return _apiProvider.getServerInfo(cancelToken: cancelToken);
  }

  Future<HealthStatusModel> checkHealth({CancelToken? cancelToken}) {
    return _apiProvider.checkHealth(cancelToken: cancelToken);
  }

  Future<String> fetchApiDocs({CancelToken? cancelToken}) {
    return _apiProvider.getApiDocs(cancelToken: cancelToken);
  }

  Future<List<DeviceModel>> fetchDevices({CancelToken? cancelToken}) {
    return _apiProvider.getDevices(cancelToken: cancelToken);
  }

  Future<List<AdminDeviceModel>> fetchAdminRegistry({
    CancelToken? cancelToken,
  }) {
    return _apiProvider.getAdminRegistry(cancelToken: cancelToken);
  }

  Future<DeviceModel> fetchDeviceDetails(
    String deviceId, {
    CancelToken? cancelToken,
  }) {
    return _apiProvider.getDeviceDetails(deviceId, cancelToken: cancelToken);
  }

  Future<RegisteredDeviceResponseModel> registerDevice({
    String? deviceId,
    required String name,
    String location = '',
    CancelToken? cancelToken,
  }) {
    return _apiProvider.registerDevice(
      deviceId: deviceId,
      name: name,
      location: location,
      cancelToken: cancelToken,
    );
  }

  Future<AdminDeviceModel> updateDevice({
    required String deviceId,
    String? name,
    String? location,
    CancelToken? cancelToken,
  }) {
    return _apiProvider.updateDevice(
      deviceId: deviceId,
      name: name,
      location: location,
      cancelToken: cancelToken,
    );
  }

  Future<DeleteDeviceResponseModel> deleteDevice(
    String deviceId, {
    CancelToken? cancelToken,
  }) {
    return _apiProvider.deleteDevice(deviceId, cancelToken: cancelToken);
  }

  Future<SystemStatusModel> fetchSystemStatus({CancelToken? cancelToken}) {
    return _apiProvider.getSystemStatus(cancelToken: cancelToken);
  }

  Future<CommandModel> queueCommand({
    required String deviceId,
    required String target,
    required bool turnOn,
    CancelToken? cancelToken,
  }) {
    return _apiProvider.sendCommand(
      deviceId: deviceId,
      device: target,
      state: turnOn ? 'ON' : 'OFF',
      cancelToken: cancelToken,
    );
  }
}
