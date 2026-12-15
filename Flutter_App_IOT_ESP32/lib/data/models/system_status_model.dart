import 'device_model.dart';

/// Overall system status response model for `GET /api/status`.
class SystemStatusModel {
  final int count;
  final List<DeviceModel> devices;

  const SystemStatusModel({
    required this.count,
    required this.devices,
  });

  int get onlineCount => devices.where((d) => d.connected).length;
  int get offlineCount => devices.where((d) => !d.connected).length;

  factory SystemStatusModel.fromJson(Map<String, dynamic> json) {
    final rawDevices = json['devices'];
    final parsedDevices = rawDevices is List
        ? rawDevices
            .whereType<Map<String, dynamic>>()
            .map(DeviceModel.fromJson)
            .toList()
        : <DeviceModel>[];

    final rawCount = json['count'];
    final count = rawCount is num ? rawCount.toInt() : parsedDevices.length;

    return SystemStatusModel(
      count: count,
      devices: parsedDevices,
    );
  }
}
