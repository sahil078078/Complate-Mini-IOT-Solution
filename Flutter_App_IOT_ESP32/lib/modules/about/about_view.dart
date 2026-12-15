import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/controllers/backend_controller.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/nexhome_logo.dart';
import '../../core/widgets/status_badge.dart';

/// About screen displaying NEXHOME branding, app version, backend, and ESP32 architecture info.
class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final backend = Get.find<BackendController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('About NEXHOME')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const NexhomeLogo(size: 72),
                        const SizedBox(height: 14),
                        Text(
                          AppConstants.appName,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: 24,
                            letterSpacing: 1.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppConstants.appSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.accentCyan,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Obx(
                          () => StatusBadge(
                            label:
                                'Version ${app.appVersion.value} (Build ${app.buildNumber.value})',
                            color: AppColors.primaryBlue,
                            showDot: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Obx(
                      () => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Backend Integration',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 12),
                          _InfoRow(
                            label: 'Base URL',
                            value: backend.backendUrl.value,
                          ),
                          const Divider(height: 16),
                          _InfoRow(
                            label: 'Health Status',
                            value: backend.isBackendConnected.value
                                ? 'Healthy'
                                : 'Disconnected',
                          ),
                          const Divider(height: 16),
                          const _InfoRow(
                            label: 'Admin Auth Header',
                            value: 'X-Admin-Key',
                          ),
                          const Divider(height: 16),
                          _InfoRow(
                            label: 'Admin Key Configured',
                            value: backend.hasAdminApiKey.value
                                ? (backend.isUsingAssetAdminKey.value
                                    ? 'Yes (assets/secure.json)'
                                    : 'Yes (Secure Storage)')
                                : 'No',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ESP32 IoT Architecture',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '• Controls ESP32-WROOM-32 nodes over a REST command queue.\n'
                          '• ${AppConstants.ledRelayChannel} controls room lighting.\n'
                          '• ${AppConstants.fanRelayChannel} controls the ventilation fan.\n'
                          '• Commands return 202 Queued and confirm only after ESP32 hardware acknowledgement.\n'
                          '• Device Bearer tokens are strictly isolated to ESP32 firmware.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            height: 1.55,
                          ),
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
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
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
    );
  }
}
