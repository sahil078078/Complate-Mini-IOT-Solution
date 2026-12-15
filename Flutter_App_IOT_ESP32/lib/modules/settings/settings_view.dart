import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/status_badge.dart';
import 'settings_controller.dart';

/// Settings screen for backend URL configuration, Admin API Key, theme, and polling.
class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 680;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 28 : 16,
                vertical: 14,
              ),
              children: [
                // Backend Configuration Section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Obx(() {
                      final backend = controller.backend;
                      final isConnected = backend.isBackendConnected.value;
                      final isTesting = backend.isTestingConnection.value;
                      final urlError = controller.urlValidationError.value;
                      final statusMessage = controller.statusMessage.value;
                      final statusIsError = controller.statusIsError.value;
                      final backendErr = backend.backendError.value;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.dns_rounded,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Backend Connection',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge(
                                label:
                                    isConnected ? 'Connected' : 'Disconnected',
                                color: isConnected
                                    ? AppColors.successGreen
                                    : AppColors.errorRed,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Active Backend URL',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                SelectableText(
                                  backend.backendUrl.value,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (backend.lastCheckedAt.value != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Last health check: ${DateFormatter.formatTimestamp(backend.lastCheckedAt.value)}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: controller.urlTextController,
                            onChanged: controller.onUrlChanged,
                            keyboardType: TextInputType.url,
                            decoration: InputDecoration(
                              labelText: 'Backend Base URL',
                              hintText: 'http://192.168.29.214:3000',
                              helperText:
                                  'Supports local HTTP (LAN) and HTTPS tunnel URLs.',
                              errorText: urlError,
                              prefixIcon: const Icon(Icons.link_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: controller.adminKeyTextController,
                            obscureText: controller.obscureAdminKey.value,
                            decoration: InputDecoration(
                              labelText: 'Admin API Key (X-Admin-Key)',
                              hintText: 'Loaded from assets/secure.json',
                              helperText: backend.isUsingAssetAdminKey.value
                                  ? 'Loaded from assets/secure.json (editable override supported).'
                                  : 'Using custom key saved in secure storage.',
                              prefixIcon: const Icon(Icons.vpn_key_outlined),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: controller.obscureAdminKey.value
                                        ? 'Show Key'
                                        : 'Hide Key',
                                    onPressed:
                                        controller.toggleAdminKeyVisibility,
                                    icon: Icon(
                                      controller.obscureAdminKey.value
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                  if (!backend.isUsingAssetAdminKey.value &&
                                      backend.hasAdminApiKey.value)
                                    IconButton(
                                      tooltip: 'Reload from assets/secure.json',
                                      onPressed:
                                          controller.resetAdminKeyToAsset,
                                      icon: const Icon(
                                        Icons.restore_rounded,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (statusMessage != null || backendErr != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: (statusIsError || statusMessage == null
                                        ? AppColors.errorRed
                                        : AppColors.successGreen)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (statusIsError || statusMessage == null
                                          ? AppColors.errorRed
                                          : AppColors.successGreen)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                statusMessage ?? backendErr ?? '',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: (statusIsError || statusMessage == null)
                                      ? AppColors.errorRed
                                      : AppColors.successGreen,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final testBtn = OutlinedButton.icon(
                                onPressed:
                                    isTesting || controller.isSaving.value
                                        ? null
                                        : controller.testConnection,
                                icon: isTesting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.network_check_rounded),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    isTesting
                                        ? 'Testing...'
                                        : 'Test Connection',
                                    maxLines: 1,
                                  ),
                                ),
                              );
                              final saveBtn = ElevatedButton.icon(
                                onPressed:
                                    controller.isSaving.value || isTesting
                                        ? null
                                        : controller.saveBackendSettings,
                                icon: controller.isSaving.value
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.save_rounded),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    controller.isSaving.value
                                        ? 'Saving...'
                                        : 'Save',
                                    maxLines: 1,
                                  ),
                                ),
                              );

                              if (constraints.maxWidth < 330) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    testBtn,
                                    const SizedBox(height: 10),
                                    saveBtn,
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  Expanded(child: testBtn),
                                  const SizedBox(width: 12),
                                  Expanded(child: saveBtn),
                                ],
                              );
                            },
                          ),
                        ],
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),

                // Appearance Section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Obx(
                      () => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.palette_outlined,
                                color: AppColors.accentCyan,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Appearance',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  label: Text(
                                    'Dark',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  icon: Icon(Icons.dark_mode_outlined, size: 18),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  label: Text(
                                    'Light',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  icon: Icon(
                                    Icons.light_mode_outlined,
                                    size: 18,
                                  ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  label: Text(
                                    'System',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  icon: Icon(
                                    Icons.brightness_auto_outlined,
                                    size: 18,
                                  ),
                                ),
                              ],
                              selected: {controller.app.themeMode.value},
                              onSelectionChanged: (selected) {
                                if (selected.isNotEmpty) {
                                  controller.changeThemeMode(selected.first);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Application & Polling Section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Obx(
                      () => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.tune_rounded,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Application',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dashboard Polling Interval',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(fontSize: 14),
                                    ),
                                    Text(
                                      'Automatic refresh cadence while active',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              DropdownButton<int>(
                                value: controller
                                    .backend.refreshIntervalSeconds.value,
                                borderRadius: BorderRadius.circular(12),
                                items: AppConstants.availableRefreshIntervals
                                    .map(
                                      (sec) => DropdownMenuItem<int>(
                                        value: sec,
                                        child: Text('${sec}s'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    controller.changeRefreshInterval(value);
                                  }
                                },
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.info_outline_rounded),
                            title: const Text(
                              'App Version',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                'v${controller.app.appVersion.value} (${controller.app.buildNumber.value})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.home_outlined),
                            title: const Text(
                              'About ${AppConstants.appName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: const Text(
                              AppConstants.appSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Get.toNamed(AppRoutes.about),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
