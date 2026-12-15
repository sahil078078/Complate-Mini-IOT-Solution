import 'dart:async';
import 'package:dio/dio.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../data/models/command_model.dart';
import '../../data/models/device_model.dart';
import '../../data/repositories/iot_repository.dart';

enum CommandPhase {
  idle,
  submitting,
  queued,
  confirmed,
  expired,
  failed,
}

/// UI-facing status snapshot for a single output command (LED or Fan).
class CommandFeedback {
  final CommandPhase phase;
  final String message;
  final CommandModel? command;

  const CommandFeedback({
    required this.phase,
    required this.message,
    this.command,
  });

  const CommandFeedback.idle()
      : phase = CommandPhase.idle,
        message = '',
        command = null;

  bool get isBusy =>
      phase == CommandPhase.submitting || phase == CommandPhase.queued;
}

/// Shared command execution & confirmation handler used by both Dashboard and
/// Device Details controllers so command polling logic is never duplicated.
class CommandExecutionRunner {
  CommandExecutionRunner(this._repository);

  final IotRepository _repository;
  final Map<String, bool> _cancelledTokens = {};

  void cancelAll() {
    for (final key in _cancelledTokens.keys.toList()) {
      _cancelledTokens[key] = true;
    }
  }

  void cancelKey(String runKey) {
    _cancelledTokens[runKey] = true;
  }

  /// Submits a command to `POST /api/devices/:deviceId/commands`, displays a
  /// temporary queued state on HTTP 202, and polls `GET /api/devices/:deviceId`
  /// until the backend confirms the hardware output state or the command expires.
  Future<void> execute({
    required String runKey,
    required DeviceModel device,
    required String target,
    required bool desiredState,
    required void Function(CommandFeedback feedback) onFeedback,
    required void Function(DeviceModel updatedDevice) onDeviceUpdated,
    CancelToken? requestCancelToken,
  }) async {
    _cancelledTokens[runKey] = false;
    final label = target.toUpperCase();
    final stateText = desiredState ? 'ON' : 'OFF';

    onFeedback(
      CommandFeedback(
        phase: CommandPhase.submitting,
        message: 'Submitting $label $stateText command...',
      ),
    );

    CommandModel queuedCommand;
    try {
      queuedCommand = await _repository.queueCommand(
        deviceId: device.deviceId,
        target: target,
        turnOn: desiredState,
        cancelToken: requestCancelToken,
      );
    } on ApiException catch (e) {
      if (_isCancelled(runKey) || e.isCancelled) return;
      onFeedback(
        CommandFeedback(
          phase: CommandPhase.failed,
          message: e.message,
        ),
      );
      return;
    } catch (e) {
      if (_isCancelled(runKey)) return;
      onFeedback(
        CommandFeedback(
          phase: CommandPhase.failed,
          message: 'Failed to submit command: $e',
        ),
      );
      return;
    }

    if (_isCancelled(runKey)) return;

    // 202 Accepted means queued ONLY, never physically executed yet.
    onFeedback(
      CommandFeedback(
        phase: CommandPhase.queued,
        message: 'Command queued ($stateText). Waiting for ESP32 confirmation...',
        command: queuedCommand,
      ),
    );

    final expiresAt = queuedCommand.expiresAt?.toUtc() ??
        DateTime.now().toUtc().add(
              const Duration(seconds: AppConstants.commandExpirySeconds),
            );
    final deadline = expiresAt.add(const Duration(seconds: 1));

    while (!_isCancelled(runKey)) {
      await Future<void>.delayed(AppConstants.commandPollInterval);
      if (_isCancelled(runKey)) return;

      try {
        final refreshed = await _repository.fetchDeviceDetails(
          device.deviceId,
          cancelToken: requestCancelToken,
        );
        if (_isCancelled(runKey)) return;

        onDeviceUpdated(refreshed);

        if (refreshed.outputs.stateFor(target) == desiredState) {
          onFeedback(
            CommandFeedback(
              phase: CommandPhase.confirmed,
              message: '$label confirmed $stateText by ${refreshed.name}.',
              command: queuedCommand,
            ),
          );
          return;
        }
      } on ApiException catch (e) {
        if (_isCancelled(runKey) || e.isCancelled) return;
        // Transient fetch error before expiry; only fail if deadline passed.
        if (DateTime.now().toUtc().isAfter(deadline)) {
          onFeedback(
            CommandFeedback(
              phase: CommandPhase.failed,
              message: 'Could not verify $label command: ${e.message}',
              command: queuedCommand,
            ),
          );
          return;
        }
      }

      if (DateTime.now().toUtc().isAfter(deadline)) {
        onFeedback(
          CommandFeedback(
            phase: CommandPhase.expired,
            message:
                '$label command expired (~${AppConstants.commandExpirySeconds}s). '
                'ESP32 did not acknowledge.',
            command: queuedCommand,
          ),
        );
        return;
      }
    }
  }

  bool _isCancelled(String runKey) => _cancelledTokens[runKey] == true;
}
