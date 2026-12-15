import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/controllers/backend_controller.dart';
import '../../core/utils/url_validator.dart';
import '../admin/admin_controller.dart';
import '../dashboard/dashboard_controller.dart';
import '../devices/device_controller.dart';

/// Controls Settings UI state: backend URL, Admin API Key, connection testing,
/// theme selection, and polling refresh interval.
class SettingsController extends GetxController {
  SettingsController({
    required AppController appController,
    required BackendController backendController,
  })  : _appController = appController,
        _backendController = backendController;

  final AppController _appController;
  final BackendController _backendController;

  late final TextEditingController urlTextController;
  late final TextEditingController adminKeyTextController;

  final RxnString urlValidationError = RxnString();
  final RxnString statusMessage = RxnString();
  final RxBool statusIsError = false.obs;
  final RxBool obscureAdminKey = true.obs;
  final RxBool isSaving = false.obs;

  BackendController get backend => _backendController;
  AppController get app => _appController;

  @override
  void onInit() {
    super.onInit();
    urlTextController = TextEditingController(
      text: _backendController.backendUrl.value,
    );
    adminKeyTextController = TextEditingController();
    _loadAdminKeyIntoField();
  }

  Future<void> _loadAdminKeyIntoField() async {
    final key = await _backendController.readSavedAdminKey();
    if (!isClosed) {
      adminKeyTextController.text = key;
    }
  }

  void toggleAdminKeyVisibility() {
    obscureAdminKey.value = !obscureAdminKey.value;
  }

  void onUrlChanged(String value) {
    if (urlValidationError.value != null) {
      urlValidationError.value = UrlValidator.validate(value);
    }
  }

  /// Validates and saves backend URL + Admin API Key, recreates Dio, clears
  /// cached device data, tests `/api/health`, and reloads dashboard/devices.
  Future<void> saveBackendSettings() async {
    final rawUrl = urlTextController.text;
    final validationError = UrlValidator.validate(rawUrl);
    urlValidationError.value = validationError;
    if (validationError != null) {
      statusMessage.value = validationError;
      statusIsError.value = true;
      return;
    }

    isSaving.value = true;
    statusMessage.value = null;

    final normalized = UrlValidator.normalize(rawUrl);
    urlTextController.text = normalized;

    final connected = await _backendController.applyConfiguration(
      rawUrl: normalized,
      adminApiKey: adminKeyTextController.text,
    );

    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().refreshDashboard();
    }
    if (Get.isRegistered<DeviceController>()) {
      await Get.find<DeviceController>().loadDevices();
    }
    if (Get.isRegistered<AdminController>()) {
      await Get.find<AdminController>().loadAdminData();
    }

    isSaving.value = false;
    if (connected) {
      statusIsError.value = false;
      statusMessage.value =
          'Saved and connected to $normalized.';
    } else {
      statusIsError.value = true;
      statusMessage.value = _backendController.backendError.value ??
          'Settings saved, but backend at $normalized is unreachable.';
    }
  }

  /// Tests connection against the currently entered URL (if changed, validates
  /// and saves/applies it first, or tests the active backend URL if unchanged).
  Future<void> testConnection() async {
    final rawUrl = urlTextController.text;
    final validationError = UrlValidator.validate(rawUrl);
    urlValidationError.value = validationError;
    if (validationError != null) {
      statusMessage.value = validationError;
      statusIsError.value = true;
      return;
    }

    final normalized = UrlValidator.normalize(rawUrl);
    final currentActive = _backendController.backendUrl.value;

    // If user typed a new URL or Admin Key, apply configuration so Test Connection
    // verifies the exact URL and credentials displayed in the form.
    final currentKey = await _backendController.readSavedAdminKey();
    if (normalized != currentActive ||
        adminKeyTextController.text.trim() != currentKey) {
      await saveBackendSettings();
      return;
    }

    statusMessage.value = null;
    final connected = await _backendController.testConnection();
    if (connected) {
      statusIsError.value = false;
      statusMessage.value = 'Backend healthy at $currentActive.';
    } else {
      statusIsError.value = true;
      statusMessage.value = _backendController.backendError.value ??
          'Unable to reach backend at $currentActive.';
    }
  }

  Future<void> resetAdminKeyToAsset() async {
    final assetKey = await _backendController.resetAdminKeyToAsset();
    adminKeyTextController.text = assetKey;
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().refreshDashboard();
    }
    if (Get.isRegistered<DeviceController>()) {
      await Get.find<DeviceController>().loadDevices();
    }
    if (Get.isRegistered<AdminController>()) {
      await Get.find<AdminController>().loadAdminData();
    }
    statusIsError.value = false;
    statusMessage.value = assetKey.isNotEmpty
        ? 'Admin API Key reloaded from assets/secure.json.'
        : 'Admin API Key cleared (no key found in assets/secure.json).';
  }

  Future<void> changeThemeMode(ThemeMode mode) async {
    await _appController.setThemeMode(mode);
  }

  Future<void> changeRefreshInterval(int seconds) async {
    await _backendController.updateRefreshInterval(seconds);
  }

  @override
  void onClose() {
    urlTextController.dispose();
    adminKeyTextController.dispose();
    super.onClose();
  }
}
