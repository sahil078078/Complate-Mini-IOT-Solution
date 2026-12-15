/// Application-wide constants for NEXHOME.
abstract final class AppConstants {
  static const String appName = 'NEXHOME';
  static const String appSubtitle = 'Smart Home Automation';
  static const String fallbackVersion = '1.0.0';

  /// Default polling interval in seconds for dashboard refresh.
  static const int defaultRefreshIntervalSeconds = 5;
  static const List<int> availableRefreshIntervals = [3, 5, 10, 15, 30];

  /// Backend command TTL is 30 seconds by default.
  static const int commandExpirySeconds = 30;
  static const Duration commandPollInterval = Duration(seconds: 2);

  /// Relay channel hardware mapping on ESP32-WROOM-32 DevKit V1.
  static const String ledRelayChannel = 'Relay CH1 • GPIO 32';
  static const String fanRelayChannel = 'Relay CH2 • GPIO 33';

  /// Bundled asset config path for admin API key.
  static const String secureAssetPath = 'assets/secure.json';
}
