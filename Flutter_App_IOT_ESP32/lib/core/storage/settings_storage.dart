import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';
import '../constants/api_constants.dart';
import '../constants/app_constants.dart';
import '../constants/storage_keys.dart';
import '../utils/url_validator.dart';

/// Persists application settings in GetStorage and sensitive keys in
/// FlutterSecureStorage, falling back to `assets/secure.json` for Admin API Key.
class SettingsStorage {
  SettingsStorage({
    GetStorage? box,
    FlutterSecureStorage? secureStorage,
    AssetBundle? assetBundle,
  })  : _box = box ?? GetStorage(StorageKeys.storageContainer),
        _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _assetBundle = assetBundle ?? rootBundle;

  final GetStorage _box;
  final FlutterSecureStorage _secureStorage;
  final AssetBundle _assetBundle;

  static Future<void> init() async {
    await GetStorage.init(StorageKeys.storageContainer);
  }

  /// Returns the saved backend URL, or [ApiConstants.defaultBaseUrl] only if
  /// no URL has ever been saved. Never silently overwrites a saved URL.
  String getBackendUrl() {
    final saved = _box.read<String>(StorageKeys.backendUrl);
    if (saved == null || saved.trim().isEmpty) {
      return ApiConstants.defaultBaseUrl;
    }
    return UrlValidator.normalize(saved);
  }

  bool hasSavedBackendUrl() {
    final saved = _box.read<String>(StorageKeys.backendUrl);
    return saved != null && saved.trim().isNotEmpty;
  }

  Future<void> saveBackendUrl(String url) async {
    final normalized = UrlValidator.normalize(url);
    await _box.write(StorageKeys.backendUrl, normalized);
  }

  ThemeMode getThemeMode() {
    final raw = _box.read<String>(StorageKeys.themeMode);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      case 'dark':
      default:
        return ThemeMode.dark;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await _box.write(StorageKeys.themeMode, value);
  }

  int getRefreshIntervalSeconds() {
    final saved = _box.read<int>(StorageKeys.refreshIntervalSeconds);
    if (saved == null || saved < 2 || saved > 120) {
      return AppConstants.defaultRefreshIntervalSeconds;
    }
    return saved;
  }

  Future<void> saveRefreshIntervalSeconds(int seconds) async {
    await _box.write(StorageKeys.refreshIntervalSeconds, seconds);
  }

  String? getSelectedDeviceId() {
    return _box.read<String>(StorageKeys.selectedDeviceId);
  }

  Future<void> saveSelectedDeviceId(String? deviceId) async {
    if (deviceId == null || deviceId.isEmpty) {
      await _box.remove(StorageKeys.selectedDeviceId);
    } else {
      await _box.write(StorageKeys.selectedDeviceId, deviceId);
    }
  }

  /// Extracts `adminApiKey` from a JSON string loaded from `assets/secure.json`.
  static String parseAdminApiKeyFromJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        final raw = decoded['adminApiKey'] ??
            decoded['admin_api_key'] ??
            decoded['ADMIN_API_KEY'];
        if (raw is String) {
          return raw.trim();
        }
      }
    } catch (_) {
      // Return empty string when JSON is malformed.
    }
    return '';
  }

  /// Reads the Admin API Key bundled in `assets/secure.json`.
  Future<String> loadAdminApiKeyFromAsset() async {
    try {
      final rawJson = await _assetBundle.loadString(AppConstants.secureAssetPath);
      return parseAdminApiKeyFromJson(rawJson);
    } catch (_) {
      return '';
    }
  }

  /// Returns true if the user saved a custom Admin API Key override in secure storage.
  Future<bool> hasAdminKeyOverride() async {
    try {
      final value = await _secureStorage.read(key: StorageKeys.adminApiKey);
      return value != null && value.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Returns the user-overridden Admin API Key if set, otherwise loads from `assets/secure.json`.
  Future<String> getAdminApiKey() async {
    try {
      final saved = await _secureStorage.read(key: StorageKeys.adminApiKey);
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {
      // Fall back to bundled asset on secure-storage read failure.
    }
    return loadAdminApiKeyFromAsset();
  }

  Future<void> saveAdminApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await _secureStorage.delete(key: StorageKeys.adminApiKey);
    } else {
      await _secureStorage.write(key: StorageKeys.adminApiKey, value: trimmed);
    }
  }

  Future<void> clearAdminApiKey() async {
    await _secureStorage.delete(key: StorageKeys.adminApiKey);
  }
}
