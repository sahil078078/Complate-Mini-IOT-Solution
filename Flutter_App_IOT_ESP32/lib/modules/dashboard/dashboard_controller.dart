import 'dart:async';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/controllers/backend_controller.dart';
import '../../core/errors/api_exception.dart';
import '../../core/storage/settings_storage.dart';
import '../../core/utils/command_execution_runner.dart';
import '../../data/models/device_model.dart';
import '../../data/models/system_status_model.dart';
import '../../data/repositories/iot_repository.dart';

/// Controls the main smart-home dashboard, device polling, and LED/Fan commands.
class DashboardController extends GetxController {
  DashboardController({
    required IotRepository repository,
    required SettingsStorage storage,
    required BackendController backendController,
    required AppController appController,
  })  : _repository = repository,
        _storage = storage,
        _backendController = backendController,
        _appController = appController,
        _commandRunner = CommandExecutionRunner(repository);

  final IotRepository _repository;
  final SettingsStorage _storage;
  final BackendController _backendController;
  final AppController _appController;
  final CommandExecutionRunner _commandRunner;

  final RxBool isLoading = false.obs;
  final RxBool isRefreshing = false.obs;
  final RxList<DeviceModel> devices = <DeviceModel>[].obs;
  final Rxn<DeviceModel> selectedDevice = Rxn<DeviceModel>();
  final Rxn<DeviceModel> selectedDeviceStatus = Rxn<DeviceModel>();
  final Rxn<SystemStatusModel> systemStatus = Rxn<SystemStatusModel>();

  final RxBool isLedLoading = false.obs;
  final RxBool isFanLoading = false.obs;
  final Rx<CommandFeedback> ledFeedback =
      const CommandFeedback.idle().obs;
  final Rx<CommandFeedback> fanFeedback =
      const CommandFeedback.idle().obs;
  final RxString commandStatus = ''.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<DateTime> lastUpdatedAt = Rxn<DateTime>();

  Timer? _pollingTimer;
  CancelToken? _activeCancelToken;
  bool _inFlightRequest = false;
  Worker? _lifecycleWorker;
  Worker? _intervalWorker;
  Worker? _configWorker;

  bool get isBackendConnected => _backendController.isBackendConnected.value;

  @override
  void onInit() {
    super.onInit();
    _lifecycleWorker = ever<bool>(_appController.isAppInForeground, (inForeground) {
      if (inForeground) {
        _startPolling();
        refreshDashboard(silent: true);
      } else {
        _stopPolling();
        _cancelPendingRefresh();
      }
    });

    _intervalWorker = ever<int>(_backendController.refreshIntervalSeconds, (_) {
      if (_appController.isAppInForeground.value) {
        _startPolling();
      }
    });

    _configWorker = ever<int>(_backendController.configRevision, (_) {
      clearCache();
      refreshDashboard();
    });

    refreshDashboard();
    _startPolling();
  }

  void _startPolling() {
    _stopPolling();
    final seconds = _backendController.refreshIntervalSeconds.value;
    _pollingTimer = Timer.periodic(
      Duration(seconds: seconds),
      (_) {
        if (_appController.isAppInForeground.value && !_inFlightRequest) {
          refreshDashboard(silent: true);
        }
      },
    );
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  void _cancelPendingRefresh() {
    if (_activeCancelToken != null && !_activeCancelToken!.isCancelled) {
      _activeCancelToken!.cancel('Cancelled by dashboard lifecycle');
    }
    _activeCancelToken = null;
  }

  /// Clears cached devices and resets command state (e.g. on backend URL change).
  void clearCache() {
    _cancelPendingRefresh();
    _commandRunner.cancelAll();
    _inFlightRequest = false;
    devices.clear();
    selectedDevice.value = null;
    selectedDeviceStatus.value = null;
    systemStatus.value = null;
    isLedLoading.value = false;
    isFanLoading.value = false;
    ledFeedback.value = const CommandFeedback.idle();
    fanFeedback.value = const CommandFeedback.idle();
    commandStatus.value = '';
    errorMessage.value = null;
    lastUpdatedAt.value = null;
  }

  /// Fetches `/api/devices`, `/api/status`, and `/api/devices/:deviceId` for
  /// the selected device without overlapping duplicate requests.
  Future<void> refreshDashboard({bool silent = false}) async {
    if (_inFlightRequest) return;
    _inFlightRequest = true;

    if (!silent && devices.isEmpty) {
      isLoading.value = true;
    } else if (!silent) {
      isRefreshing.value = true;
    }

    _cancelPendingRefresh();
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    try {
      final fetchedDevices = await _repository.fetchDevices(
        cancelToken: cancelToken,
      );
      if (cancelToken.isCancelled) return;

      _backendController.markConnectionHealthyFromData();
      errorMessage.value = null;
      devices.assignAll(fetchedDevices);

      // Fetch aggregate status (/api/status) cleanly if available.
      try {
        final aggStatus = await _repository.fetchSystemStatus(
          cancelToken: cancelToken,
        );
        if (!cancelToken.isCancelled) {
          systemStatus.value = aggStatus;
        }
      } on ApiException catch (e) {
        if (e.isCancelled) return;
      }

      if (fetchedDevices.isEmpty) {
        selectedDevice.value = null;
        selectedDeviceStatus.value = null;
        lastUpdatedAt.value = DateTime.now();
        return;
      }

      final targetId =
          selectedDevice.value?.deviceId ?? _storage.getSelectedDeviceId();
      final matched = fetchedDevices.firstWhereOrNull(
        (d) => d.deviceId == targetId,
      );
      final chosen = matched ?? fetchedDevices.first;

      await _storage.saveSelectedDeviceId(chosen.deviceId);

      // Refresh full single-device state from GET /api/devices/:deviceId
      final detailed = await _repository.fetchDeviceDetails(
        chosen.deviceId,
        cancelToken: cancelToken,
      );
      if (cancelToken.isCancelled) return;

      _applyUpdatedDevice(detailed);
      lastUpdatedAt.value = DateTime.now();
    } on ApiException catch (e) {
      if (e.isCancelled) return;
      errorMessage.value = e.message;
      if (e.isNetworkError) {
        _backendController.markConnectionError(e.message);
      }
    } catch (e) {
      errorMessage.value = 'Unable to load dashboard data: $e';
    } finally {
      _inFlightRequest = false;
      isLoading.value = false;
      isRefreshing.value = false;
    }
  }

  /// Switches the active dashboard device and fetches its latest details.
  Future<void> selectDevice(DeviceModel device) async {
    if (selectedDevice.value?.deviceId == device.deviceId) return;

    _commandRunner.cancelAll();
    isLedLoading.value = false;
    isFanLoading.value = false;
    ledFeedback.value = const CommandFeedback.idle();
    fanFeedback.value = const CommandFeedback.idle();
    commandStatus.value = '';

    selectedDevice.value = device;
    selectedDeviceStatus.value = device;
    await _storage.saveSelectedDeviceId(device.deviceId);

    try {
      final detailed = await _repository.fetchDeviceDetails(device.deviceId);
      _applyUpdatedDevice(detailed);
      lastUpdatedAt.value = DateTime.now();
      errorMessage.value = null;
    } on ApiException catch (e) {
      if (!e.isCancelled) {
        errorMessage.value = e.message;
      }
    }
  }

  /// Toggles `led` or `fan` using `POST /api/devices/:deviceId/commands` and
  /// confirms actual hardware execution via backend device polling.
  Future<void> toggleOutput(String target) async {
    final device = selectedDevice.value;
    if (device == null) {
      commandStatus.value = 'No device selected.';
      return;
    }

    final isLed = target == 'led';
    if (isLed && isLedLoading.value) return;
    if (!isLed && isFanLoading.value) return;

    final currentOutput = isLed ? device.outputs.led : device.outputs.fan;
    final desiredState = !currentOutput;

    if (isLed) {
      isLedLoading.value = true;
    } else {
      isFanLoading.value = true;
    }

    await _commandRunner.execute(
      runKey: 'dashboard_${device.deviceId}_$target',
      device: device,
      target: target,
      desiredState: desiredState,
      onDeviceUpdated: _applyUpdatedDevice,
      onFeedback: (feedback) {
        if (isLed) {
          ledFeedback.value = feedback;
          if (!feedback.isBusy) {
            isLedLoading.value = false;
          }
        } else {
          fanFeedback.value = feedback;
          if (!feedback.isBusy) {
            isFanLoading.value = false;
          }
        }
        commandStatus.value = feedback.message;
      },
    );
  }

  void syncUpdatedDeviceFromExternal(DeviceModel updated) {
    _applyUpdatedDevice(updated);
  }

  void _applyUpdatedDevice(DeviceModel updated) {
    final idx = devices.indexWhere((d) => d.deviceId == updated.deviceId);
    if (idx >= 0) {
      devices[idx] = updated;
    } else {
      devices.add(updated);
    }

    if (selectedDevice.value == null ||
        selectedDevice.value!.deviceId == updated.deviceId) {
      selectedDevice.value = updated;
      selectedDeviceStatus.value = updated;
    }
  }

  @override
  void onClose() {
    _stopPolling();
    _cancelPendingRefresh();
    _commandRunner.cancelAll();
    _lifecycleWorker?.dispose();
    _intervalWorker?.dispose();
    _configWorker?.dispose();
    super.onClose();
  }
}
