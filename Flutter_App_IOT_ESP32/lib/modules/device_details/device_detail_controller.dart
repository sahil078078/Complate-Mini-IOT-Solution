import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../core/errors/api_exception.dart';
import '../../core/utils/command_execution_runner.dart';
import '../../data/models/device_model.dart';
import '../../data/repositories/iot_repository.dart';
import '../dashboard/dashboard_controller.dart';
import '../devices/device_controller.dart';

/// Controller for the single Device Details screen (`GET /api/devices/:deviceId`).
class DeviceDetailController extends GetxController {
  DeviceDetailController({required IotRepository repository})
      : _repository = repository,
        _commandRunner = CommandExecutionRunner(repository);

  final IotRepository _repository;
  final CommandExecutionRunner _commandRunner;

  final RxBool isLoading = false.obs;
  final Rxn<DeviceModel> device = Rxn<DeviceModel>();
  final RxnString errorMessage = RxnString();

  final RxBool isLedLoading = false.obs;
  final RxBool isFanLoading = false.obs;
  final Rx<CommandFeedback> ledFeedback =
      const CommandFeedback.idle().obs;
  final Rx<CommandFeedback> fanFeedback =
      const CommandFeedback.idle().obs;
  final RxString commandStatus = ''.obs;

  late final String deviceId;
  CancelToken? _detailCancelToken;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is DeviceModel) {
      deviceId = args.deviceId;
      device.value = args;
    } else if (args is String) {
      deviceId = args;
    } else {
      deviceId = Get.parameters['deviceId'] ?? '';
    }

    if (deviceId.isNotEmpty) {
      loadDeviceDetails();
    } else {
      errorMessage.value = 'No device ID provided.';
    }
  }

  Future<void> loadDeviceDetails({bool silent = false}) async {
    if (deviceId.isEmpty) return;

    _detailCancelToken?.cancel('Replaced by newer details request');
    final cancelToken = CancelToken();
    _detailCancelToken = cancelToken;

    if (!silent && device.value == null) {
      isLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final fetched = await _repository.fetchDeviceDetails(
        deviceId,
        cancelToken: cancelToken,
      );
      if (cancelToken.isCancelled) return;
      _syncUpdatedDevice(fetched);
    } on ApiException catch (e) {
      if (e.isCancelled) return;
      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = 'Unable to load device details: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleOutput(String target) async {
    final current = device.value;
    if (current == null) return;

    final isLed = target == 'led';
    if (isLed && isLedLoading.value) return;
    if (!isLed && isFanLoading.value) return;

    final currentOutput = isLed ? current.outputs.led : current.outputs.fan;
    final desiredState = !currentOutput;

    if (isLed) {
      isLedLoading.value = true;
    } else {
      isFanLoading.value = true;
    }

    await _commandRunner.execute(
      runKey: 'detail_${current.deviceId}_$target',
      device: current,
      target: target,
      desiredState: desiredState,
      onDeviceUpdated: _syncUpdatedDevice,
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

  void _syncUpdatedDevice(DeviceModel updated) {
    device.value = updated;
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().syncUpdatedDeviceFromExternal(updated);
    }
    if (Get.isRegistered<DeviceController>()) {
      final list = Get.find<DeviceController>().devices;
      final idx = list.indexWhere((d) => d.deviceId == updated.deviceId);
      if (idx >= 0) {
        list[idx] = updated;
      }
    }
  }

  @override
  void onClose() {
    _detailCancelToken?.cancel('DeviceDetailController disposed');
    _commandRunner.cancelAll();
    super.onClose();
  }
}
