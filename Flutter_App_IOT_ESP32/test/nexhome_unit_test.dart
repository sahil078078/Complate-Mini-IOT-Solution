import 'package:flutter_test/flutter_test.dart';
import 'package:nexhome/core/storage/settings_storage.dart';
import 'package:nexhome/core/utils/url_validator.dart';
import 'package:nexhome/data/models/admin_device_model.dart';
import 'package:nexhome/data/models/command_model.dart';
import 'package:nexhome/data/models/delete_device_response_model.dart';
import 'package:nexhome/data/models/device_model.dart';
import 'package:nexhome/data/models/health_status_model.dart';
import 'package:nexhome/data/models/server_info_model.dart';
import 'package:nexhome/data/models/system_status_model.dart';

void main() {
  group('UrlValidator', () {
    test('normalizes trailing slashes and whitespace', () {
      expect(
        UrlValidator.normalize('  http://192.168.29.214:3000///  '),
        'http://192.168.29.214:3000',
      );
      expect(
        UrlValidator.normalize('https://example-tunnel.ngrok-free.app/'),
        'https://example-tunnel.ngrok-free.app',
      );
    });

    test('accepts HTTP LAN and HTTPS tunnel URLs and rejects invalid ones', () {
      expect(UrlValidator.validate('http://192.168.29.214:3000'), isNull);
      expect(
        UrlValidator.validate('https://example-tunnel.ngrok-free.app'),
        isNull,
      );
      expect(UrlValidator.validate(''), isNotNull);
      expect(UrlValidator.validate('ftp://192.168.1.1:21'), isNotNull);
      expect(UrlValidator.validate('192.168.29.214:3000'), isNotNull);
    });
  });

  group('Backend Models', () {
    test('parses DeviceModel with nullable distance and negative temperature', () {
      final device = DeviceModel.fromJson({
        'deviceId': 'ESP32-Main-Hall',
        'name': 'Main Hall Controller',
        'location': 'Hall room',
        'createdAt': '2026-12-12T12:05:38.304Z',
        'lastSeenAt': '2026-12-12T12:59:13.117Z',
        'connected': true,
        'sensors': {
          'temperature': {
            'value': -3.3,
            'unit': 'C',
            'updatedAt': '2026-12-12T12:57:51.139Z',
          },
          'distance': {
            'value': null,
            'unit': 'cm',
            'updatedAt': null,
          },
        },
        'outputs': {'led': false, 'fan': true},
        'lastTelemetryAt': '2026-12-12T12:57:51.139Z',
        'firmware': 'ESP32-IOT-1.0',
      });

      expect(device.deviceId, 'ESP32-Main-Hall');
      expect(device.connected, isTrue);
      expect(device.sensors.temperature.isAvailable, isTrue);
      expect(device.sensors.temperature.value, -3.3);
      expect(device.sensors.distance.isAvailable, isFalse);
      expect(device.sensors.distance.value, isNull);
      expect(device.sensors.distance.formattedValue(), '--');
      expect(device.outputs.led, isFalse);
      expect(device.outputs.fan, isTrue);
      expect(device.firmware, 'ESP32-IOT-1.0');
    });

    test('parses HealthStatusModel, CommandModel, and SystemStatusModel', () {
      final health = HealthStatusModel.fromJson({
        'success': true,
        'status': 'healthy',
        'timestamp': '2026-12-12T12:00:47.033Z',
      });
      expect(health.isHealthy, isTrue);

      final cmd = CommandModel.fromJson({
        'commandId': 'ee6e0545-6494-4a71-b069-fb3680b1f9f9',
        'deviceId': 'ESP32-Main-Hall',
        'device': 'led',
        'state': 'ON',
        'status': 'pending',
        'createdAt': '2026-12-12T12:59:58.140Z',
        'expiresAt': '2026-12-12T13:00:28.140Z',
        'acknowledgedAt': null,
        'error': null,
      });
      expect(cmd.desiredBoolState, isTrue);
      expect(cmd.isPending, isTrue);

      final status = SystemStatusModel.fromJson({
        'count': 1,
        'devices': [
          {
            'deviceId': 'ESP32-001',
            'name': 'Bedroom Controller',
            'location': 'Bedroom',
            'connected': false,
          },
        ],
      });
      expect(status.count, 1);
      expect(status.onlineCount, 0);
      expect(status.offlineCount, 1);
    });
  });

  group('SettingsStorage secure.json parser', () {
    test('extracts adminApiKey cleanly and handles malformed JSON', () {
      expect(
        SettingsStorage.parseAdminApiKeyFromJson(
          '{"adminApiKey": "  my-secret-key  "}',
        ),
        'my-secret-key',
      );
      expect(SettingsStorage.parseAdminApiKeyFromJson('invalid-json'), '');
      expect(SettingsStorage.parseAdminApiKeyFromJson('{}'), '');
    });
  });

  group('Admin & Server Models', () {
    test('parses ServerInfoModel, AdminDeviceModel, and DeleteDeviceResponseModel', () {
      final server = ServerInfoModel.fromJson({
        'name': 'ESP32 Multi-Device IoT Backend',
        'status': 'running',
        'apiBase': '/api',
        'docs': '/docs',
      });
      expect(server.isRunning, isTrue);
      expect(server.apiBase, '/api');

      final adminDev = AdminDeviceModel.fromJson({
        'deviceId': 'ESP32-123456',
        'name': 'Postman Test Device',
        'location': 'Postman Test Room',
        'token': 'abc123token',
        'createdAt': '2026-12-15T07:00:00.000Z',
      });
      expect(adminDev.deviceId, 'ESP32-123456');
      expect(adminDev.token, 'abc123token');

      final deleted = DeleteDeviceResponseModel.fromJson({
        'deviceId': 'ESP32-123456',
        'message': 'Device and related data deleted',
      });
      expect(deleted.deviceId, 'ESP32-123456');
      expect(deleted.message, contains('deleted'));
    });
  });
}
