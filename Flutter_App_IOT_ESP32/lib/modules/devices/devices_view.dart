import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../core/widgets/error_banner_widget.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/device_model.dart';
import 'device_controller.dart';

/// Displays all registered ESP32 devices from `GET /api/devices` with search and registration.
class DevicesView extends GetView<DeviceController> {
  const DevicesView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 680;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Devices',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Devices',
            onPressed: controller.loadDevices,
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.registerDevice),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Register'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: const Size(0, 38),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final filtered = controller.filteredDevices;
          final error = controller.errorMessage.value;
          final totalCount = controller.devices.length;
          final onlineCount =
              controller.devices.where((d) => d.connected).length;

          return RefreshIndicator(
            onRefresh: controller.loadDevices,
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
                        vertical: 12,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          TextField(
                            onChanged: controller.updateSearchQuery,
                            decoration: const InputDecoration(
                              hintText: 'Search by name, ID, or location...',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                          if (totalCount > 0) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Showing ${filtered.length} of $totalCount devices',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(fontSize: 12),
                                  ),
                                ),
                                StatusBadge(
                                  label: '$onlineCount online',
                                  color: onlineCount > 0
                                      ? AppColors.successGreen
                                      : AppColors.secondaryText,
                                  compact: true,
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (error != null) ...[
                            ErrorBannerWidget(
                              message: error,
                              onRetry: controller.loadDevices,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (controller.isLoading.value &&
                              controller.devices.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 80),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (controller.devices.isEmpty)
                            EmptyStateWidget(
                              icon: Icons.developer_board_rounded,
                              title: 'No Devices Found',
                              subtitle:
                                  'Register an ESP32 node with your backend to monitor sensors and control relays.',
                              actionLabel: 'Register New Device',
                              onAction: () =>
                                  Get.toNamed(AppRoutes.registerDevice),
                            )
                          else if (filtered.isEmpty)
                            EmptyStateWidget(
                              icon: Icons.search_off_rounded,
                              title: 'No Matching Devices',
                              subtitle:
                                  'No registered devices matched "${controller.searchQuery.value}".',
                            )
                          else
                            ...filtered.map(
                              (device) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _DeviceListTile(
                                  device: device,
                                  theme: theme,
                                  onTap: () => Get.toNamed(
                                    AppRoutes.deviceDetails,
                                    arguments: device,
                                  ),
                                ),
                              ),
                            ),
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

class _DeviceListTile extends StatelessWidget {
  const _DeviceListTile({
    required this.device,
    required this.theme,
    required this.onTap,
  });

  final DeviceModel device;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tempText = device.sensors.temperature.isAvailable
        ? '${device.sensors.temperature.value!.toStringAsFixed(1)} °C'
        : '--';
    final distText = device.sensors.distance.isAvailable
        ? '${device.sensors.distance.value!.toStringAsFixed(1)} cm'
        : '--';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${device.deviceId} • ${device.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  device.connected
                      ? StatusBadge.online(compact: true)
                      : StatusBadge.offline(compact: true),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _MiniChip(
                    icon: Icons.lightbulb_outline_rounded,
                    label: 'LED: ${device.outputs.led ? "ON" : "OFF"}',
                    color: device.outputs.led
                        ? AppColors.warningOrange
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  _MiniChip(
                    icon: Icons.air_rounded,
                    label: 'Fan: ${device.outputs.fan ? "ON" : "OFF"}',
                    color: device.outputs.fan
                        ? AppColors.accentCyan
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  _MiniChip(
                    icon: Icons.thermostat_rounded,
                    label: tempText,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  _MiniChip(
                    icon: Icons.straighten_rounded,
                    label: distText,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Last seen: ${DateFormatter.formatTimestamp(device.lastSeenAt)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}
