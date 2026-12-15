/// Ephemeral registration payload returned once by `POST /api/devices`.
///
/// The `token` field is intentionally never persisted or logged by the app.
class RegisteredDeviceResponseModel {
  final String deviceId;
  final String name;
  final String location;
  final String? token;
  final String message;

  const RegisteredDeviceResponseModel({
    required this.deviceId,
    required this.name,
    required this.location,
    this.token,
    required this.message,
  });

  factory RegisteredDeviceResponseModel.fromJson(Map<String, dynamic> json) {
    return RegisteredDeviceResponseModel(
      deviceId: json['deviceId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      token: json['token']?.toString(),
      message: json['message']?.toString() ??
          'Device registered. Save the token securely if shown.',
    );
  }
}
