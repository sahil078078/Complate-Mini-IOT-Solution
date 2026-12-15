/// Response model for `GET /api/health`.
class HealthStatusModel {
  final bool success;
  final String status;
  final DateTime? timestamp;

  const HealthStatusModel({
    required this.success,
    required this.status,
    this.timestamp,
  });

  bool get isHealthy => success && status.toLowerCase() == 'healthy';

  factory HealthStatusModel.fromJson(Map<String, dynamic> json) {
    return HealthStatusModel(
      success: json['success'] == true,
      status: json['status']?.toString() ?? 'unknown',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString())
          : null,
    );
  }
}
