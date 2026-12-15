import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/error_banner_widget.dart';
import '../../data/models/registered_device_response_model.dart';
import 'device_controller.dart';

/// Screen for registering a new ESP32 controller via `POST /api/devices`.
///
/// Displays any returned device token strictly once in an ephemeral reveal/copy
/// panel without persisting or logging the token.
class RegisterDeviceView extends StatefulWidget {
  const RegisterDeviceView({super.key});

  @override
  State<RegisterDeviceView> createState() => _RegisterDeviceViewState();
}

class _RegisterDeviceViewState extends State<RegisterDeviceView> {
  final _formKey = GlobalKey<FormState>();
  final _deviceIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();

  RegisteredDeviceResponseModel? _registrationResult;
  bool _revealToken = false;

  static final RegExp _deviceIdRegex = RegExp(r'^[A-Za-z0-9_-]{3,64}$');

  @override
  void dispose() {
    _deviceIdController.dispose();
    _nameController.dispose();
    _locationController.dispose();
    _registrationResult = null;
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final deviceController = Get.find<DeviceController>();
    final result = await deviceController.registerDevice(
      deviceId: _deviceIdController.text.trim(),
      name: _nameController.text.trim(),
      location: _locationController.text.trim(),
    );

    if (result != null && mounted) {
      setState(() {
        _registrationResult = result;
        _revealToken = false;
      });
    }
  }

  Future<void> _copyToken(String token) async {
    await Clipboard.setData(ClipboardData(text: token));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Device token copied to clipboard.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deviceController = Get.find<DeviceController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Register Device')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: _registrationResult != null
                  ? _RegistrationSuccessPanel(
                      result: _registrationResult!,
                      revealToken: _revealToken,
                      onToggleReveal: () =>
                          setState(() => _revealToken = !_revealToken),
                      onCopyToken: _copyToken,
                      onDone: () => Get.back<void>(),
                    )
                  : Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'New ESP32 Controller',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Register a device with the backend to generate its firmware Bearer token.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Obx(() {
                                final err =
                                    deviceController.registrationError.value;
                                if (err == null) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: ErrorBannerWidget(message: err),
                                );
                              }),
                              TextFormField(
                                controller: _deviceIdController,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Device ID (Optional)',
                                  hintText: 'Leave blank to auto-generate',
                                  helperText:
                                      'Optional: 3–64 letters, numbers, _ or -. Auto-generated if empty.',
                                  prefixIcon: Icon(Icons.tag_rounded),
                                ),
                                validator: (value) {
                                  final v = value?.trim() ?? '';
                                  if (v.isEmpty) return null;
                                  if (!_deviceIdRegex.hasMatch(v)) {
                                    return 'Use 3–64 letters, numbers, underscores, or hyphens.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _nameController,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Device Name',
                                  hintText: 'e.g., Main Hall Controller',
                                  prefixIcon: Icon(Icons.memory_rounded),
                                ),
                                validator: (value) {
                                  final v = value?.trim() ?? '';
                                  if (v.isEmpty) {
                                    return 'Device Name is required.';
                                  }
                                  if (v.length > 100) {
                                    return 'Device Name must be at most 100 characters.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _locationController,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: 'Location (Optional)',
                                  hintText: 'e.g., Hall room',
                                  prefixIcon: Icon(Icons.room_outlined),
                                ),
                                validator: (value) {
                                  final v = value?.trim() ?? '';
                                  if (v.length > 200) {
                                    return 'Location must be at most 200 characters.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 22),
                              Obx(
                                () => SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        deviceController.isRegistering.value
                                            ? null
                                            : _submit,
                                    icon: deviceController.isRegistering.value
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.add_circle_outline_rounded,
                                          ),
                                    label: Text(
                                      deviceController.isRegistering.value
                                          ? 'Registering...'
                                          : 'Register Device',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegistrationSuccessPanel extends StatelessWidget {
  const _RegistrationSuccessPanel({
    required this.result,
    required this.revealToken,
    required this.onToggleReveal,
    required this.onCopyToken,
    required this.onDone,
  });

  final RegisteredDeviceResponseModel result;
  final bool revealToken;
  final VoidCallback onToggleReveal;
  final ValueChanged<String> onCopyToken;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final token = result.token;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.successGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.successGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Device Registered',
                        style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                      ),
                      Text(
                        '${result.name} (${result.deviceId})',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Location: ${result.location}',
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
            if (token != null && token.isNotEmpty) ...[
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warningOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.warningOrange.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.key_rounded,
                          size: 18,
                          color: AppColors.warningOrange,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'One-Time Device Token',
                            style: TextStyle(
                              color: AppColors.warningOrange,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${result.message} Flash this token into your ESP32 firmware configuration manually — Flutter does not store or send device tokens.',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SelectableText(
                        revealToken ? token : '•' * 36,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: onToggleReveal,
                          icon: Icon(
                            revealToken
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 17,
                          ),
                          label: Text(revealToken ? 'Hide' : 'Reveal'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => onCopyToken(token),
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('Copy Token'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onDone,
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
