import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/command_execution_runner.dart';

/// Reusable relay output control card for LED or Fan.
///
/// Reflects strictly the backend-confirmed output state and blocks duplicate
/// taps while a command is submitting or awaiting ESP32 acknowledgement.
class ControlCard extends StatefulWidget {
  const ControlCard({
    super.key,
    required this.title,
    required this.channelInfo,
    required this.icon,
    required this.isOn,
    required this.isLoading,
    required this.feedback,
    required this.onToggle,
    this.activeColor = AppColors.primaryBlue,
    this.animateSpinWhenOn = false,
  });

  final String title;
  final String channelInfo;
  final IconData icon;
  final bool isOn;
  final bool isLoading;
  final CommandFeedback feedback;
  final VoidCallback onToggle;
  final Color activeColor;
  final bool animateSpinWhenOn;

  @override
  State<ControlCard> createState() => _ControlCardState();
}

class _ControlCardState extends State<ControlCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant ControlCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOn != widget.isOn ||
        oldWidget.animateSpinWhenOn != widget.animateSpinWhenOn) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.animateSpinWhenOn && widget.isOn) {
      _spinController.repeat();
    } else {
      _spinController.stop();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        widget.isOn ? widget.activeColor : theme.colorScheme.onSurfaceVariant;

    return Card(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: widget.isOn
              ? Border.all(color: widget.activeColor.withValues(alpha: 0.45))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: widget.isOn
                        ? widget.activeColor.withValues(alpha: 0.16)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: widget.animateSpinWhenOn && widget.isOn
                      ? RotationTransition(
                          turns: _spinController,
                          child: Icon(widget.icon, color: accent, size: 24),
                        )
                      : Icon(widget.icon, color: accent, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.channelInfo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                if (widget.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  ),
                Switch(
                  value: widget.isOn,
                  onChanged: widget.isLoading ? null : (_) => widget.onToggle(),
                  thumbColor: WidgetStateProperty.all(Colors.white),
                  activeTrackColor: widget.activeColor,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Actual State',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.isOn
                        ? AppColors.successGreen.withValues(alpha: 0.14)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.isOn ? 'ON' : 'OFF',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.isOn
                          ? AppColors.successGreen
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            if (widget.feedback.phase != CommandPhase.idle) ...[
              const SizedBox(height: 10),
              _FeedbackBanner(feedback: widget.feedback),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.feedback});

  final CommandFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (feedback.phase) {
      CommandPhase.submitting => (AppColors.primaryBlue, Icons.sync_rounded),
      CommandPhase.queued => (AppColors.accentCyan, Icons.schedule_rounded),
      CommandPhase.confirmed => (
          AppColors.successGreen,
          Icons.check_circle_outline_rounded,
        ),
      CommandPhase.expired => (
          AppColors.warningOrange,
          Icons.timer_off_outlined,
        ),
      CommandPhase.failed => (AppColors.errorRed, Icons.error_outline_rounded),
      CommandPhase.idle => (AppColors.secondaryText, Icons.info_outline),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              feedback.message,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
