import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/error_banner_widget.dart';
import '../../core/widgets/status_badge.dart';
import '../dashboard/dashboard_controller.dart';
import '../dashboard/widgets/control_card.dart';
import '../dashboard/widgets/sensor_card.dart';
import '../main_shell/main_shell_controller.dart';
import 'device_detail_controller.dart';

/// Detailed view of a single ESP32 controller loaded from `GET /api/devices/:deviceId`.
class DeviceDetailView extends GetView<DeviceDetailController> {
  const DeviceDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 680;

    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(
            controller.device.value?.name ?? 'Device Details',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Device',
            onPressed: () => controller.loadDeviceDetails(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final device = controller.device.value;
          final error = controller.errorMessage.value;

          if (controller.isLoading.value && device == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (device == null) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: ErrorBannerWidget(
                message: error ?? 'Device details unavailable.',
                onRetry: () => controller.loadDeviceDetails(),
              ),
            );
          }

          final ledCard = ControlCard(
            title: 'LED Light',
            channelInfo: AppConstants.ledRelayChannel,
            icon: device.outputs.led
                ? Icons.lightbulb_rounded
                : Icons.lightbulb_outline_rounded,
            isOn: device.outputs.led,
            isLoading: controller.isLedLoading.value,
            feedback: controller.ledFeedback.value,
            activeColor: AppColors.warningOrange,
            onToggle: () => controller.toggleOutput('led'),
          );

          final fanCard = ControlCard(
            title: 'Cooling Fan',
            channelInfo: AppConstants.fanRelayChannel,
            icon: Icons.cyclone_rounded,
            isOn: device.outputs.fan,
            isLoading: controller.isFanLoading.value,
            feedback: controller.fanFeedback.value,
            activeColor: AppColors.accentCyan,
            animateSpinWhenOn: true,
            onToggle: () => controller.toggleOutput('fan'),
          );

          final tempCard = SensorCard(
            title: 'Temperature',
            icon: Icons.thermostat_rounded,
            reading: device.sensors.temperature,
            accentColor: AppColors.warningOrange,
            displayUnitOverride: '°C',
          );

          final distanceCard = SensorCard(
            title: 'Distance',
            icon: Icons.straighten_rounded,
            reading: device.sensors.distance,
            accentColor: AppColors.accentCyan,
          );

          return RefreshIndicator(
            onRefresh: () => controller.loadDeviceDetails(),
            color: AppColors.primaryBlue,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 28 : 16,
                    vertical: 14,
                  ),
                  children: [
                    if (error != null) ...[
                      ErrorBannerWidget(
                        message: error,
                        onRetry: () => controller.loadDeviceDetails(),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.memory_rounded,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        device.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(fontSize: 17.5),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        device.deviceId,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                device.connected
                                    ? StatusBadge.online()
                                    : StatusBadge.offline(),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  if (Get.isRegistered<DashboardController>()) {
                                    Get.find<DashboardController>()
                                        .selectDevice(device);
                                  }
                                  if (Get.isRegistered<MainShellController>()) {
                                    Get.find<MainShellController>()
                                        .changeTab(0);
                                  }
                                  Get.back<void>();
                                },
                                icon: const Icon(
                                  Icons.dashboard_outlined,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Control on Home Dashboard',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isWide) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: ledCard),
                          const SizedBox(width: 14),
                          Expanded(child: fanCard),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: tempCard),
                          const SizedBox(width: 14),
                          Expanded(child: distanceCard),
                        ],
                      ),
                    ] else ...[
                      ledCard,
                      const SizedBox(height: 12),
                      fanCard,
                      const SizedBox(height: 16),
                      tempCard,
                      const SizedBox(height: 12),
                      distanceCard,
                    ],
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Device Metadata',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontSize: 15),
                            ),
                            const SizedBox(height: 12),
                            _MetaRow(label: 'Device ID', value: device.deviceId),
                            _MetaRow(label: 'Location', value: device.location),
                            _MetaRow(
                              label: 'Connection State',
                              value: device.connected
                                  ? 'Connected'
                                  : 'Disconnected',
                            ),
                            _MetaRow(
                              label: 'Firmware',
                              value: (device.firmware?.isNotEmpty == true)
                                  ? device.firmware!
                                  : 'Not reported',
                            ),
                            _MetaRow(
                              label: 'Last Seen',
                              value: DateFormatter.formatTimestamp(
                                device.lastSeenAt,
                              ),
                            ),
                            _MetaRow(
                              label: 'Last Telemetry',
                              value: DateFormatter.formatTimestamp(
                                device.lastTelemetryAt,
                              ),
                            ),
                            _MetaRow(
                              label: 'Registered At',
                              value: DateFormatter.formatTimestamp(
                                device.createdAt,
                              ),
                              showDivider: false,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 6,
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}
