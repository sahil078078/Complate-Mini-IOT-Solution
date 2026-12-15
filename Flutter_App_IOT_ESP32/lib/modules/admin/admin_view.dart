import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../app/controllers/backend_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../core/widgets/error_banner_widget.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/admin_device_model.dart';
import 'admin_controller.dart';

/// Admin management screen for backend status/docs, device registry, tokens,
/// metadata updates (PATCH), and permanent device deletion (DELETE).
class AdminView extends GetView<AdminController> {
  const AdminView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backend = Get.find<BackendController>();
    final isWide = MediaQuery.sizeOf(context).width >= 680;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Admin Console',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'View API Docs',
            onPressed: () => _openApiDocsSheet(context),
            icon: const Icon(Icons.description_outlined),
          ),
          IconButton(
            tooltip: 'Refresh Registry',
            onPressed: controller.loadAdminData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.registerDevice),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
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
          final error = controller.errorMessage.value;
          final actionMsg = controller.actionMessage.value;
          final actionIsErr = controller.actionIsError.value;
          final items = controller.filteredRegistry;
          final total = controller.registryDevices.length;

          return RefreshIndicator(
            onRefresh: controller.loadAdminData,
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
                          _ServerOverviewCard(
                            backend: backend,
                            controller: controller,
                            onViewDocs: () => _openApiDocsSheet(context),
                          ),
                          const SizedBox(height: 14),
                          if (error != null) ...[
                            ErrorBannerWidget(
                              message: error,
                              onRetry: controller.loadAdminData,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (actionMsg != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: (actionIsErr
                                        ? AppColors.errorRed
                                        : AppColors.successGreen)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (actionIsErr
                                          ? AppColors.errorRed
                                          : AppColors.successGreen)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    actionIsErr
                                        ? Icons.error_outline_rounded
                                        : Icons.check_circle_outline_rounded,
                                    size: 18,
                                    color: actionIsErr
                                        ? AppColors.errorRed
                                        : AppColors.successGreen,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      actionMsg,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: actionIsErr
                                            ? AppColors.errorRed
                                            : AppColors.successGreen,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Device Registry ($total)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                              Text(
                                'GET /api/devices/registry',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            onChanged: controller.updateSearchQuery,
                            decoration: const InputDecoration(
                              hintText: 'Filter registry by name, ID, or room...',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (controller.isLoading.value &&
                              controller.registryDevices.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 64),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (controller.registryDevices.isEmpty)
                            EmptyStateWidget(
                              icon: Icons.admin_panel_settings_outlined,
                              title: 'Registry Empty',
                              subtitle:
                                  'No ESP32 devices are registered yet, or admin authentication is required.',
                              actionLabel: 'Register Device',
                              onAction: () =>
                                  Get.toNamed(AppRoutes.registerDevice),
                            )
                          else if (items.isEmpty)
                            EmptyStateWidget(
                              icon: Icons.search_off_rounded,
                              title: 'No Matching Registry Entries',
                              subtitle:
                                  'No registered devices matched "${controller.searchQuery.value}".',
                            )
                          else
                            ...items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _RegistryDeviceCard(
                                  device: item,
                                  isRevealed:
                                      controller.isTokenRevealed(item.deviceId),
                                  isDeleting:
                                      controller.deletingDeviceId.value ==
                                          item.deviceId,
                                  onToggleReveal: () => controller
                                      .toggleRevealToken(item.deviceId),
                                  onCopyId: () => _copyValue(
                                    context,
                                    item.deviceId,
                                    'Device ID copied.',
                                  ),
                                  onCopyToken: () => _copyValue(
                                    context,
                                    item.token,
                                    'Device token copied.',
                                  ),
                                  onEdit: () => _openEditDialog(context, item),
                                  onDetails: () => Get.toNamed(
                                    AppRoutes.deviceDetails,
                                    arguments: item.deviceId,
                                  ),
                                  onDelete: () =>
                                      _confirmDeleteDialog(context, item),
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

  Future<void> _copyValue(
    BuildContext context,
    String value,
    String confirmation,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(confirmation),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openApiDocsSheet(BuildContext context) async {
    final theme = Theme.of(context);
    final docsFuture = controller.loadApiDocs();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Backend API Docs (/docs)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: FutureBuilder<String?>(
                      future: docsFuture,
                      builder: (_, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final text = snapshot.data;
                        if (text == null || text.isEmpty) {
                          return Center(
                            child: Text(
                              controller.actionMessage.value ??
                                  'Unable to load API docs from backend.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          );
                        }
                        return SingleChildScrollView(
                          controller: scrollController,
                          child: SelectableText(
                            text,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openEditDialog(
    BuildContext context,
    AdminDeviceModel device,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: device.name);
    final locCtrl = TextEditingController(text: device.location);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Update Device'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.deviceId,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Device Name',
                      prefixIcon: Icon(Icons.memory_rounded),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Name cannot be empty.';
                      if (v.length > 100) return 'Maximum 100 characters.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: locCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      prefixIcon: Icon(Icons.room_outlined),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.length > 200) return 'Maximum 200 characters.';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.updateDeviceMetadata(
        deviceId: device.deviceId,
        name: nameCtrl.text.trim(),
        location: locCtrl.text.trim(),
      );
    }

    nameCtrl.dispose();
    locCtrl.dispose();
  }

  Future<void> _confirmDeleteDialog(
    BuildContext context,
    AdminDeviceModel device,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.errorRed),
              SizedBox(width: 8),
              Expanded(child: Text('Delete Device?')),
            ],
          ),
          content: Text(
            'This will permanently remove "${device.name}" (${device.deviceId}) '
            'and all associated runtime commands/data from the backend. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.errorRed,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete Permanently'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.deleteDevice(device.deviceId);
    }
  }
}

class _ServerOverviewCard extends StatelessWidget {
  const _ServerOverviewCard({
    required this.backend,
    required this.controller,
    required this.onViewDocs,
  });

  final BackendController backend;
  final AdminController controller;
  final VoidCallback onViewDocs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = controller.serverInfo.value;
    final status = controller.systemStatus.value;
    final isHealthy = controller.healthStatus.value?.isHealthy ??
        backend.isBackendConnected.value;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info?.name ?? 'ESP32 IoT Backend',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        backend.backendUrl.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(
                  label: isHealthy ? 'Healthy' : 'Offline',
                  color: isHealthy ? AppColors.successGreen : AppColors.errorRed,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: 'API: ${info?.apiBase ?? "/api"}',
                  color: AppColors.accentCyan,
                  showDot: false,
                  compact: true,
                ),
                StatusBadge(
                  label: 'Registered: ${status?.count ?? controller.registryDevices.length}',
                  color: AppColors.primaryBlue,
                  showDot: false,
                  compact: true,
                ),
                StatusBadge(
                  label: 'Online: ${status?.onlineCount ?? 0}',
                  color: AppColors.successGreen,
                  showDot: false,
                  compact: true,
                ),
                TextButton.icon(
                  onPressed: onViewDocs,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 15),
                  label: const Text('/docs', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RegistryDeviceCard extends StatelessWidget {
  const _RegistryDeviceCard({
    required this.device,
    required this.isRevealed,
    required this.isDeleting,
    required this.onToggleReveal,
    required this.onCopyId,
    required this.onCopyToken,
    required this.onEdit,
    required this.onDetails,
    required this.onDelete,
  });

  final AdminDeviceModel device;
  final bool isRevealed;
  final bool isDeleting;
  final VoidCallback onToggleReveal;
  final VoidCallback onCopyId;
  final VoidCallback onCopyToken;
  final VoidCallback onEdit;
  final VoidCallback onDetails;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locationLabel =
        device.location.isNotEmpty ? device.location : 'Unassigned';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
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
                        '$locationLabel • Created ${DateFormatter.formatTimestamp(device.createdAt)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Device ID',
                          style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5),
                        ),
                        SelectableText(
                          device.deviceId,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy Device ID',
                    visualDensity: VisualDensity.compact,
                    onPressed: onCopyId,
                    icon: const Icon(Icons.copy_rounded, size: 17),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ESP32 Bearer Token',
                          style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5),
                        ),
                        SelectableText(
                          isRevealed ? device.token : '•' * 28,
                          maxLines: 2,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isRevealed ? 'Hide Token' : 'Reveal Token',
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleReveal,
                    icon: Icon(
                      isRevealed
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy Token',
                    visualDensity: VisualDensity.compact,
                    onPressed: onCopyToken,
                    icon: const Icon(Icons.copy_rounded, size: 17),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: isDeleting ? null : onEdit,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit', style: TextStyle(fontSize: 12.5)),
                ),
                OutlinedButton.icon(
                  onPressed: isDeleting ? null : onDetails,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Status', style: TextStyle(fontSize: 12.5)),
                ),
                OutlinedButton.icon(
                  onPressed: isDeleting ? null : onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.errorRed,
                    side: BorderSide(
                      color: AppColors.errorRed.withValues(alpha: 0.45),
                    ),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: isDeleting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.errorRed,
                          ),
                        )
                      : const Icon(Icons.delete_outline_rounded, size: 16),
                  label: Text(
                    isDeleting ? 'Deleting...' : 'Delete',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
