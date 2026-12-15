/// Queued command model returned by `POST /api/devices/:deviceId/commands`.
class CommandModel {
  final String commandId;
  final String deviceId;
  final String device;
  final String state;
  final String status;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? acknowledgedAt;
  final String? error;

  const CommandModel({
    required this.commandId,
    required this.deviceId,
    required this.device,
    required this.state,
    required this.status,
    this.createdAt,
    this.expiresAt,
    this.acknowledgedAt,
    this.error,
  });

  bool get desiredBoolState => state.toUpperCase() == 'ON';
  bool get isPending => status == 'pending';
  bool get isExecuted => status == 'executed';
  bool get isExpired => status == 'expired';
  bool get isFailed => status == 'failed';

  factory CommandModel.fromJson(Map<String, dynamic> json) {
    return CommandModel(
      commandId: json['commandId']?.toString() ?? '',
      deviceId: json['deviceId']?.toString() ?? '',
      device: json['device']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
      acknowledgedAt: json['acknowledgedAt'] != null
          ? DateTime.tryParse(json['acknowledgedAt'].toString())
          : null,
      error: json['error']?.toString(),
    );
  }
}
