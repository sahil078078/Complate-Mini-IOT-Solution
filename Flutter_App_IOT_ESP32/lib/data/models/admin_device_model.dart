/// Admin registry entry returned by `GET /api/devices/registry` and `PATCH /api/devices/:deviceId`.
class AdminDeviceModel {
  final String deviceId;
  final String name;
  final String location;
  final String token;
  final DateTime? createdAt;

  const AdminDeviceModel({
    required this.deviceId,
    required this.name,
    required this.location,
    required this.token,
    this.createdAt,
  });

  factory AdminDeviceModel.fromJson(Map<String, dynamic> json) {
    final deviceId = json['deviceId']?.toString() ?? '';
    final rawName = json['name']?.toString().trim();
    return AdminDeviceModel(
      deviceId: deviceId,
      name: (rawName != null && rawName.isNotEmpty) ? rawName : deviceId,
      location: json['location']?.toString() ?? '',
      token: json['token']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
