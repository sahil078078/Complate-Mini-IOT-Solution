import 'device_outputs_model.dart';
import 'sensor_model.dart';

/// Complete IoT device representation returned by `/api/devices` and `/api/devices/:deviceId`.
class DeviceModel {
  final String deviceId;
  final String name;
  final String location;
  final DateTime? createdAt;
  final DateTime? lastSeenAt;
  final bool connected;
  final SensorModel sensors;
  final DeviceOutputsModel outputs;
  final DateTime? lastTelemetryAt;
  final String? firmware;

  const DeviceModel({
    required this.deviceId,
    required this.name,
    required this.location,
    this.createdAt,
    this.lastSeenAt,
    required this.connected,
    required this.sensors,
    required this.outputs,
    this.lastTelemetryAt,
    this.firmware,
  });

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    final deviceId = json['deviceId']?.toString() ?? '';
    final rawName = json['name']?.toString().trim();
    final rawLocation = json['location']?.toString().trim();

    return DeviceModel(
      deviceId: deviceId,
      name: (rawName != null && rawName.isNotEmpty) ? rawName : deviceId,
      location: (rawLocation != null && rawLocation.isNotEmpty)
          ? rawLocation
          : 'Unassigned',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      lastSeenAt: json['lastSeenAt'] != null
          ? DateTime.tryParse(json['lastSeenAt'].toString())
          : null,
      // Always use backend's `connected` boolean directly.
      connected: json['connected'] == true,
      sensors: SensorModel.fromJson(
        json['sensors'] is Map<String, dynamic>
            ? json['sensors'] as Map<String, dynamic>
            : null,
      ),
      outputs: DeviceOutputsModel.fromJson(
        json['outputs'] is Map<String, dynamic>
            ? json['outputs'] as Map<String, dynamic>
            : null,
      ),
      lastTelemetryAt: json['lastTelemetryAt'] != null
          ? DateTime.tryParse(json['lastTelemetryAt'].toString())
          : null,
      firmware: json['firmware']?.toString(),
    );
  }
}
