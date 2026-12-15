/// Actual hardware output state reported by the ESP32 and stored by backend.
class DeviceOutputsModel {
  final bool led;
  final bool fan;

  const DeviceOutputsModel({
    required this.led,
    required this.fan,
  });

  factory DeviceOutputsModel.empty() {
    return const DeviceOutputsModel(led: false, fan: false);
  }

  factory DeviceOutputsModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return DeviceOutputsModel.empty();
    return DeviceOutputsModel(
      led: json['led'] == true,
      fan: json['fan'] == true,
    );
  }

  bool stateFor(String deviceTarget) {
    if (deviceTarget == 'led') return led;
    if (deviceTarget == 'fan') return fan;
    return false;
  }
}
