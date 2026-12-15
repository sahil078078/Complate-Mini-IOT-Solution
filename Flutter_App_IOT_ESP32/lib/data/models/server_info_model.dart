/// Response model for `GET /` server root metadata.
class ServerInfoModel {
  final String name;
  final String status;
  final String apiBase;
  final String docs;

  const ServerInfoModel({
    required this.name,
    required this.status,
    required this.apiBase,
    required this.docs,
  });

  bool get isRunning => status.toLowerCase() == 'running';

  factory ServerInfoModel.fromJson(Map<String, dynamic> json) {
    return ServerInfoModel(
      name: json['name']?.toString() ?? 'ESP32 IoT Backend',
      status: json['status']?.toString() ?? 'unknown',
      apiBase: json['apiBase']?.toString() ?? '/api',
      docs: json['docs']?.toString() ?? '/docs',
    );
  }
}
