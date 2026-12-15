/// Persistent storage keys for GetStorage and FlutterSecureStorage.
abstract final class StorageKeys {
  static const String storageContainer = 'nexhome_settings';

  // Non-sensitive persistent settings (GetStorage)
  static const String backendUrl = 'backend_url';
  static const String themeMode = 'theme_mode';
  static const String refreshIntervalSeconds = 'refresh_interval_seconds';
  static const String selectedDeviceId = 'selected_device_id';

  // Sensitive persistent credentials (FlutterSecureStorage)
  static const String adminApiKey = 'nexhome_admin_api_key';
}
