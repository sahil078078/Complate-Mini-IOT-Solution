import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/storage/settings_storage.dart';
import '../../core/utils/url_validator.dart';
import '../../data/models/health_status_model.dart';
import '../../data/repositories/iot_repository.dart';

/// Manages backend URL, Admin API Key, connection health status, and Dio reconfiguration.
class BackendController extends GetxController {
  BackendController(this._storage, this._repository);

  final SettingsStorage _storage;
  final IotRepository _repository;

  final RxString backendUrl = ApiConstants.defaultBaseUrl.obs;
  final RxBool hasSavedCustomUrl = false.obs;
  final RxBool hasAdminApiKey = false.obs;
  final RxBool isUsingAssetAdminKey = true.obs;
  final RxBool isBackendConnected = false.obs;
  final RxBool isTestingConnection = false.obs;
  final Rxn<HealthStatusModel> lastHealthStatus = Rxn<HealthStatusModel>();
  final RxnString backendError = RxnString();
  final Rxn<DateTime> lastCheckedAt = Rxn<DateTime>();
  final RxInt refreshIntervalSeconds = 5.obs;

  /// Incremented whenever backend URL or credentials change so dependent
  /// controllers clear cached data and reload cleanly.
  final RxInt configRevision = 0.obs;

  CancelToken? _healthCancelToken;

  /// Loads persisted backend URL, Admin Key (from secure storage or `assets/secure.json`),
  /// and refresh interval on app startup.
  Future<void> initFromStorage() async {
    final savedUrl = _storage.getBackendUrl();
    final hasOverride = await _storage.hasAdminKeyOverride();
    final adminKey = await _storage.getAdminApiKey();
    final interval = _storage.getRefreshIntervalSeconds();

    backendUrl.value = savedUrl;
    hasSavedCustomUrl.value = _storage.hasSavedBackendUrl();
    hasAdminApiKey.value = adminKey.isNotEmpty;
    isUsingAssetAdminKey.value = !hasOverride && adminKey.isNotEmpty;
    refreshIntervalSeconds.value = interval;

    _repository.updateConnectionConfig(
      baseUrl: savedUrl,
      adminApiKey: adminKey,
    );
  }

  Future<String> readSavedAdminKey() => _storage.getAdminApiKey();
  Future<String> readAssetAdminKey() => _storage.loadAdminApiKeyFromAsset();

  /// Checks `GET /api/health` and updates observable connection state.
  Future<bool> testConnection() async {
    _healthCancelToken?.cancel('Replaced by newer health check');
    _healthCancelToken = CancelToken();

    isTestingConnection.value = true;
    backendError.value = null;

    try {
      final health = await _repository.checkHealth(
        cancelToken: _healthCancelToken,
      );
      lastHealthStatus.value = health;
      lastCheckedAt.value = DateTime.now();
      isBackendConnected.value = health.isHealthy;
      if (!health.isHealthy) {
        backendError.value = 'Backend responded with status: ${health.status}';
      }
      return health.isHealthy;
    } on ApiException catch (e) {
      if (e.isCancelled) return isBackendConnected.value;
      isBackendConnected.value = false;
      lastHealthStatus.value = null;
      lastCheckedAt.value = DateTime.now();
      backendError.value = e.message;
      return false;
    } catch (e) {
      isBackendConnected.value = false;
      lastHealthStatus.value = null;
      lastCheckedAt.value = DateTime.now();
      backendError.value = 'Unexpected error testing backend: $e';
      return false;
    } finally {
      isTestingConnection.value = false;
    }
  }

  /// Validates, persists, and applies a new backend URL and/or Admin API Key.
  Future<bool> applyConfiguration({
    required String rawUrl,
    String? adminApiKey,
  }) async {
    final validationError = UrlValidator.validate(rawUrl);
    if (validationError != null) {
      backendError.value = validationError;
      return false;
    }

    final normalizedUrl = UrlValidator.normalize(rawUrl);
    await _storage.saveBackendUrl(normalizedUrl);
    backendUrl.value = normalizedUrl;
    hasSavedCustomUrl.value = true;

    String effectiveKey;
    if (adminApiKey != null) {
      final assetKey = await _storage.loadAdminApiKeyFromAsset();
      final trimmed = adminApiKey.trim();
      if (trimmed.isEmpty || trimmed == assetKey) {
        await _storage.clearAdminApiKey();
        effectiveKey = assetKey;
        isUsingAssetAdminKey.value = assetKey.isNotEmpty;
      } else {
        await _storage.saveAdminApiKey(trimmed);
        effectiveKey = trimmed;
        isUsingAssetAdminKey.value = false;
      }
    } else {
      final hasOverride = await _storage.hasAdminKeyOverride();
      effectiveKey = await _storage.getAdminApiKey();
      isUsingAssetAdminKey.value = !hasOverride && effectiveKey.isNotEmpty;
    }
    hasAdminApiKey.value = effectiveKey.isNotEmpty;

    _repository.updateConnectionConfig(
      baseUrl: normalizedUrl,
      adminApiKey: effectiveKey,
    );

    // Notify listeners to clear cached device data and reload from new backend.
    configRevision.value++;

    return testConnection();
  }

  /// Clears any user override and falls back to `assets/secure.json`.
  Future<String> resetAdminKeyToAsset() async {
    await _storage.clearAdminApiKey();
    final assetKey = await _storage.loadAdminApiKeyFromAsset();
    hasAdminApiKey.value = assetKey.isNotEmpty;
    isUsingAssetAdminKey.value = assetKey.isNotEmpty;
    _repository.updateConnectionConfig(
      baseUrl: backendUrl.value,
      adminApiKey: assetKey,
    );
    configRevision.value++;
    return assetKey;
  }

  Future<void> updateRefreshInterval(int seconds) async {
    refreshIntervalSeconds.value = seconds;
    await _storage.saveRefreshIntervalSeconds(seconds);
  }

  void markConnectionHealthyFromData() {
    if (!isBackendConnected.value) {
      isBackendConnected.value = true;
    }
    backendError.value = null;
  }

  void markConnectionError(String message) {
    isBackendConnected.value = false;
    backendError.value = message;
  }

  @override
  void onClose() {
    _healthCancelToken?.cancel('BackendController disposed');
    if (kDebugMode) {
      debugPrint('[BackendController] closed');
    }
    super.onClose();
  }
}
