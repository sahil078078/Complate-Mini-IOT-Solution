/// Response model for `DELETE /api/devices/:deviceId`.
class DeleteDeviceResponseModel {
  final String deviceId;
  final String message;

  const DeleteDeviceResponseModel({
    required this.deviceId,
    required this.message,
  });

  factory DeleteDeviceResponseModel.fromJson(Map<String, dynamic> json) {
    return DeleteDeviceResponseModel(
      deviceId: json['deviceId']?.toString() ?? '',
      message: json['message']?.toString() ?? 'Device deleted',
    );
  }
}
