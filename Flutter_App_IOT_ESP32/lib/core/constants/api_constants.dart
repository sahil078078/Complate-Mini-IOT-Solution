/// REST API endpoints and authentication constants for the ESP32 Node.js backend.
abstract final class ApiConstants {
  static const String defaultBaseUrl = 'http://192.168.29.214:3000';

  /// Verified admin authentication header in `middleware/adminAuth.js`.
  static const String adminKeyHeader = 'X-Admin-Key';

  // Server & Public Info Endpoints
  static const String root = '/';
  static const String health = '/api/health';
  static const String docs = '/docs';

  // Admin Endpoints (`X-Admin-Key` required)
  static const String devices = '/api/devices';
  static const String devicesRegistry = '/api/devices/registry';
  static const String status = '/api/status';

  static String deviceDetails(String deviceId) => '/api/devices/$deviceId';
  static String deviceCommands(String deviceId) =>
      '/api/devices/$deviceId/commands';

  // ---------------------------------------------------------------------------
  // DEVICE-ONLY ENDPOINTS (Used exclusively by ESP32 firmware with Bearer token)
  // Documented here for completeness. Flutter MUST NEVER invoke these endpoints.
  //
  // - POST /api/devices/:deviceId/telemetry
  // - POST /api/devices/:deviceId/heartbeat
  // - POST /api/devices/:deviceId/state
  // - GET  /api/devices/:deviceId/commands/pending
  // - POST /api/devices/:deviceId/commands/:commandId/ack
  // ---------------------------------------------------------------------------

  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration receiveTimeout = Duration(seconds: 10);
  static const Duration sendTimeout = Duration(seconds: 8);
}
