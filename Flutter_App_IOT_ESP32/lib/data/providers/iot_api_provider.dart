import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../models/admin_device_model.dart';
import '../models/api_response_model.dart';
import '../models/command_model.dart';
import '../models/delete_device_response_model.dart';
import '../models/device_model.dart';
import '../models/health_status_model.dart';
import '../models/registered_device_response_model.dart';
import '../models/server_info_model.dart';
import '../models/system_status_model.dart';

/// Low-level REST API provider communicating with the Node.js ESP32 backend.
///
/// Only server info, health, and admin endpoints are exposed here.
/// Device-only endpoints (telemetry, heartbeat, state, pending commands, ack)
/// are strictly reserved for ESP32 firmware and are never invoked by Flutter.
class IotApiProvider {
  IotApiProvider(this._dioClient);

  final DioClient _dioClient;

  String get currentBaseUrl => _dioClient.baseUrl;
  bool get hasAdminKey => _dioClient.hasAdminApiKey;

  void reconfigureClient({
    required String baseUrl,
    String? adminApiKey,
  }) {
    _dioClient.reconfigure(baseUrl: baseUrl, adminApiKey: adminApiKey);
  }

  /// GET /
  Future<ServerInfoModel> getServerInfo({CancelToken? cancelToken}) async {
    final response = await _dioClient.get(
      ApiConstants.root,
      cancelToken: cancelToken,
      skipAuth: true,
    );
    return ServerInfoModel.fromJson(_asJsonMap(response.data));
  }

  /// GET /api/health
  Future<HealthStatusModel> checkHealth({CancelToken? cancelToken}) async {
    final response = await _dioClient.get(
      ApiConstants.health,
      cancelToken: cancelToken,
      skipAuth: true,
    );
    return HealthStatusModel.fromJson(_asJsonMap(response.data));
  }

  /// GET /docs
  Future<String> getApiDocs({CancelToken? cancelToken}) async {
    final response = await _dioClient.get(
      ApiConstants.docs,
      cancelToken: cancelToken,
      skipAuth: true,
      responseType: ResponseType.plain,
    );
    return response.data?.toString() ?? '';
  }

  /// GET /api/devices
  Future<List<DeviceModel>> getDevices({CancelToken? cancelToken}) async {
    final response = await _dioClient.get(
      ApiConstants.devices,
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<List<DeviceModel>>.fromJson(json, (raw) {
      if (raw is! List) return <DeviceModel>[];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(DeviceModel.fromJson)
          .toList();
    });

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to retrieve registered devices.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// GET /api/devices/registry
  Future<List<AdminDeviceModel>> getAdminRegistry({
    CancelToken? cancelToken,
  }) async {
    final response = await _dioClient.get(
      ApiConstants.devicesRegistry,
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed =
        ApiResponseModel<List<AdminDeviceModel>>.fromJson(json, (raw) {
      if (raw is! List) return <AdminDeviceModel>[];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AdminDeviceModel.fromJson)
          .toList();
    });

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to load admin device registry.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// GET /api/devices/:deviceId
  Future<DeviceModel> getDeviceDetails(
    String deviceId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dioClient.get(
      ApiConstants.deviceDetails(Uri.encodeComponent(deviceId)),
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<DeviceModel>.fromJson(
      json,
      (raw) => DeviceModel.fromJson(_asJsonMap(raw)),
    );

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to load device details.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// POST /api/devices
  ///
  /// When [deviceId] is null or blank, the backend auto-generates an ID.
  Future<RegisteredDeviceResponseModel> registerDevice({
    String? deviceId,
    required String name,
    String location = '',
    CancelToken? cancelToken,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'location': location.trim(),
    };
    final trimmedId = deviceId?.trim();
    if (trimmedId != null && trimmedId.isNotEmpty) {
      payload['deviceId'] = trimmedId;
    }

    final response = await _dioClient.post(
      ApiConstants.devices,
      data: payload,
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<RegisteredDeviceResponseModel>.fromJson(
      json,
      (raw) => RegisteredDeviceResponseModel.fromJson(_asJsonMap(raw)),
    );

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Device registration failed.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// PATCH /api/devices/:deviceId
  Future<AdminDeviceModel> updateDevice({
    required String deviceId,
    String? name,
    String? location,
    CancelToken? cancelToken,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name.trim();
    if (location != null) payload['location'] = location.trim();

    final response = await _dioClient.patch(
      ApiConstants.deviceDetails(Uri.encodeComponent(deviceId)),
      data: payload,
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<AdminDeviceModel>.fromJson(
      json,
      (raw) => AdminDeviceModel.fromJson(_asJsonMap(raw)),
    );

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to update device metadata.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// DELETE /api/devices/:deviceId
  Future<DeleteDeviceResponseModel> deleteDevice(
    String deviceId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dioClient.delete(
      ApiConstants.deviceDetails(Uri.encodeComponent(deviceId)),
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<DeleteDeviceResponseModel>.fromJson(
      json,
      (raw) => DeleteDeviceResponseModel.fromJson(_asJsonMap(raw)),
    );

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to delete device.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// GET /api/status
  Future<SystemStatusModel> getSystemStatus({CancelToken? cancelToken}) async {
    final response = await _dioClient.get(
      ApiConstants.status,
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<SystemStatusModel>.fromJson(
      json,
      (raw) => SystemStatusModel.fromJson(_asJsonMap(raw)),
    );

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to load overall system status.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  /// POST /api/devices/:deviceId/commands
  Future<CommandModel> sendCommand({
    required String deviceId,
    required String device,
    required String state,
    CancelToken? cancelToken,
  }) async {
    final response = await _dioClient.post(
      ApiConstants.deviceCommands(Uri.encodeComponent(deviceId)),
      data: {
        'device': device,
        'state': state,
      },
      cancelToken: cancelToken,
    );
    final json = _asJsonMap(response.data);
    final parsed = ApiResponseModel<CommandModel>.fromJson(
      json,
      (raw) => CommandModel.fromJson(_asJsonMap(raw)),
    );

    if (!parsed.success || parsed.data == null) {
      throw ApiException(
        message: parsed.error ?? 'Failed to queue device command.',
        statusCode: response.statusCode,
      );
    }
    return parsed.data!;
  }

  Map<String, dynamic> _asJsonMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    throw const ApiException(message: 'Unexpected response format from server.');
  }
}
