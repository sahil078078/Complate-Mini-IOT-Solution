import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../data/models/device_model.dart';

/// Horizontal device selector allowing quick switching between registered ESP32 nodes.
class DeviceSelectorBar extends StatelessWidget {
  const DeviceSelectorBar({
    super.key,
    required this.devices,
    required this.selectedDeviceId,
    required this.onSelect,
  });

  final List<DeviceModel> devices;
  final String? selectedDeviceId;
  final ValueChanged<DeviceModel> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(devices.length, (index) {
          final device = devices[index];
          final isSelected = device.deviceId == selectedDeviceId;
          final statusColor =
              device.connected ? AppColors.successGreen : AppColors.errorRed;

          return Padding(
            padding: EdgeInsets.only(right: index == devices.length - 1 ? 0 : 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelect(device),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                constraints: const BoxConstraints(minWidth: 132, maxWidth: 220),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryBlue.withValues(alpha: 0.16)
                      : theme.cardTheme.color,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryBlue
                        : theme.dividerColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${device.location} • ${device.connected ? "Online" : "Offline"}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                            ),
                          ),
                        ],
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
