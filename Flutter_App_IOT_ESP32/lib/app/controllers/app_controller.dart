import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/storage/settings_storage.dart';

/// Manages global application state: theme, version metadata, and app lifecycle.
class AppController extends GetxController with WidgetsBindingObserver {
  AppController(this._storage);

  final SettingsStorage _storage;

  final Rx<ThemeMode> themeMode = ThemeMode.dark.obs;
  final RxString appVersion = AppConstants.fallbackVersion.obs;
  final RxString buildNumber = '1'.obs;
  final RxBool isAppInForeground = true.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    themeMode.value = _storage.getThemeMode();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) {
        appVersion.value = info.version;
      }
      if (info.buildNumber.isNotEmpty) {
        buildNumber.value = info.buildNumber;
      }
    } catch (_) {
      // Keep fallback version when platform info is unavailable.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    Get.changeThemeMode(mode);
    await _storage.saveThemeMode(mode);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (isAppInForeground.value != foreground) {
      isAppInForeground.value = foreground;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
