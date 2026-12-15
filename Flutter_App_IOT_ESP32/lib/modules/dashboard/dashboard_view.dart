import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/controllers/backend_controller.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_banner_widget.dart';
import '../../../core/widgets/nexhome_logo.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/device_model.dart';
import '../main_shell/main_shell_controller.dart';
import 'dashboard_controller.dart';
import 'widgets/control_card.dart';
import 'widgets/device_selector_bar.dart';
import 'widgets/sensor_card.dart';

/// Primary NEXHOME smart-home dashboard displaying live ESP32 devices, controls, and sensors.
class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final backend = Get.find<BackendController>();
    final shell = Get.find<MainShellController>();

    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final width = MediaQuery.sizeOf(context).width;
          final isWide = width >= 680;
          final isConnected = backend.isBackendConnected.value;
          final devices = controller.devices;
          final selected = controller.selectedDevice.value;
          final error = controller.errorMessage.value;

          return RefreshIndicator(
            onRefresh: () => controller.refreshDashboard(),
            color: AppColors.primaryBlue,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 28 : 16,
                        vertical: 14,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _DashboardHeader(
                            isBackendConnected: isConnected,
                            backendUrl: backend.backendUrl.value,
                            isRefreshing: controller.isRefreshing.value,
                            onRefresh: () => controller.refreshDashboard(),
                            onOpenSettings: () => shell.changeTab(3),
                          ),
                          const SizedBox(height: 16),
                          if (error != null) ...[
                            ErrorBannerWidget(
                              message: error,
                              onRetry: () => controller.refreshDashboard(),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (controller.isLoading.value && devices.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 80),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (devices.isEmpty)
                            EmptyStateWidget(
                              icon: Icons.devices_other_rounded,
                              title: isConnected
                                  ? 'No ESP32 Devices Registered'
                                  : 'Backend Unavailable',
                              subtitle: isConnected
                                  ? 'Register your first ESP32 controller to view telemetry and control relays.'
                                  : 'Verify your backend URL and Admin API Key in Settings, then pull to refresh.',
                              actionLabel: isConnected
                                  ? 'Register Device'
                                  : 'Open Settings',
                              onAction: () {
                                if (isConnected) {
                                  Get.toNamed(AppRoutes.registerDevice);
                                } else {
                                  shell.changeTab(3);
                                }
                              },
                            )
                          else ...[
                            _SystemSummaryRow(
                              totalDevices:
                                  controller.systemStatus.value?.count ??
                                      devices.length,
                              onlineDevices:
                                  controller.systemStatus.value?.onlineCount ??
                                      devices.where((d) => d.connected).length,
                              lastUpdatedAt: controller.lastUpdatedAt.value,
                            ),
                            const SizedBox(height: 12),
                            DeviceSelectorBar(
                              devices: devices,
                              selectedDeviceId: selected?.deviceId,
                              onSelect: controller.selectDevice,
                            ),
                            const SizedBox(height: 16),
                            if (selected != null) ...[
                              _SelectedDeviceCard(
                                device: selected,
                                onViewDetails: () => Get.toNamed(
                                  AppRoutes.deviceDetails,
                                  arguments: selected,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const _SectionTitle(
                                title: 'Relay Controls',
                                subtitle: 'Backend-verified state',
                              ),
                              const SizedBox(height: 10),
                              _ResponsivePair(
                                isWide: isWide,
                                first: ControlCard(
                                  title: 'LED Light',
                                  channelInfo: AppConstants.ledRelayChannel,
                                  icon: selected.outputs.led
                                      ? Icons.lightbulb_rounded
                                      : Icons.lightbulb_outline_rounded,
                                  isOn: selected.outputs.led,
                                  isLoading: controller.isLedLoading.value,
                                  feedback: controller.ledFeedback.value,
                                  activeColor: AppColors.warningOrange,
                                  onToggle: () => controller.toggleOutput('led'),
                                ),
                                second: ControlCard(
                                  title: 'Cooling Fan',
                                  channelInfo: AppConstants.fanRelayChannel,
                                  icon: Icons.cyclone_rounded,
                                  isOn: selected.outputs.fan,
                                  isLoading: controller.isFanLoading.value,
                                  feedback: controller.fanFeedback.value,
                                  activeColor: AppColors.accentCyan,
                                  animateSpinWhenOn: true,
                                  onToggle: () => controller.toggleOutput('fan'),
                                ),
                              ),
                              const SizedBox(height: 20),
                              _SectionTitle(
                                title: 'Live Sensors',
                                subtitle:
                                    'Telemetry: ${DateFormatter.formatRelative(selected.lastTelemetryAt)}',
                              ),
                              const SizedBox(height: 10),
                              _ResponsivePair(
                                isWide: isWide,
                                first: SensorCard(
                                  title: 'Temperature',
                                  icon: Icons.thermostat_rounded,
                                  reading: selected.sensors.temperature,
                                  accentColor: AppColors.warningOrange,
                                  displayUnitOverride: '°C',
                                ),
                                second: SensorCard(
                                  title: 'Distance',
                                  icon: Icons.straighten_rounded,
                                  reading: selected.sensors.distance,
                                  accentColor: AppColors.accentCyan,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _TelemetryFooterCard(device: selected),
                            ],
                          ],
                          const SizedBox(height: 24),
                        ]),
                      ),
                    ),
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.isBackendConnected,
    required this.backendUrl,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onOpenSettings,
  });

  final bool isBackendConnected;
  final String backendUrl;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const NexhomeLogo(size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    AppConstants.appName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      letterSpacing: 0.7,
                    ),
                  ),
                  InkWell(
                    onTap: onOpenSettings,
                    borderRadius: BorderRadius.circular(20),
                    child: StatusBadge(
                      label: isBackendConnected ? 'API Connected' : 'API Offline',
                      color: isBackendConnected
                          ? AppColors.successGreen
                          : AppColors.errorRed,
                      compact: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'Welcome home • $backendUrl',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Refresh Dashboard',
          visualDensity: VisualDensity.compact,
          onPressed: isRefreshing ? null : onRefresh,
          icon: isRefreshing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: 'Settings',
          visualDensity: VisualDensity.compact,
          onPressed: onOpenSettings,
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
  }
}

class _SystemSummaryRow extends StatelessWidget {
  const _SystemSummaryRow({
    required this.totalDevices,
    required this.onlineDevices,
    required this.lastUpdatedAt,
  });

  final int totalDevices;
  final int onlineDevices;
  final DateTime? lastUpdatedAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            '$onlineDevices of $totalDevices devices online',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            lastUpdatedAt != null
                ? 'Synced ${DateFormatter.formatTimeOnly(lastUpdatedAt)}'
                : 'Syncing...',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
        ),
      ],
    );
  }
}

class _SelectedDeviceCard extends StatelessWidget {
  const _SelectedDeviceCard({
    required this.device,
    required this.onViewDetails,
  });

  final DeviceModel device;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.memory_rounded,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontSize: 15.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${device.deviceId} • ${device.location}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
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
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.wifi_rounded,
                  size: 15,
                  color: device.connected
                      ? AppColors.successGreen
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Last seen: ${DateFormatter.formatRelative(device.lastSeenAt)} '
                    '(${DateFormatter.formatTimeOnly(device.lastSeenAt)})',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onViewDetails,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('Details', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryFooterCard extends StatelessWidget {
  const _TelemetryFooterCard({required this.device});

  final DeviceModel device;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firmwareItem = _MiniMetaItem(
      icon: Icons.developer_board_rounded,
      label: 'Firmware',
      value: (device.firmware?.isNotEmpty == true)
          ? device.firmware!
          : 'Not reported',
    );
    final telemetryItem = _MiniMetaItem(
      icon: Icons.schedule_rounded,
      label: 'Last Telemetry',
      value: DateFormatter.formatTimestamp(device.lastTelemetryAt),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 340) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  firmwareItem,
                  const Divider(height: 18),
                  telemetryItem,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(child: firmwareItem),
                  VerticalDivider(width: 16, thickness: 1, color: theme.dividerColor),
                  Expanded(child: telemetryItem),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MiniMetaItem extends StatelessWidget {
  const _MiniMetaItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
        ),
      ],
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  const _ResponsivePair({
    required this.isWide,
    required this.first,
    required this.second,
  });

  final bool isWide;
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 14),
          Expanded(child: second),
        ],
      );
    }
    return Column(
      children: [
        first,
        const SizedBox(height: 12),
        second,
      ],
    );
  }
}
