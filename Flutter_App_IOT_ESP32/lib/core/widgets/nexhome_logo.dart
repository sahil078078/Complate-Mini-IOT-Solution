import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Clean NEXHOME brand emblem used in Splash, AppBar, and About screens.
class NexhomeLogo extends StatelessWidget {
  const NexhomeLogo({
    super.key,
    this.size = 44,
    this.showBorder = true,
  });

  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: showBorder
            ? Border.all(
                color: AppColors.primaryBlue.withValues(alpha: 0.45),
                width: 1.4,
              )
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.home_rounded,
            size: size * 0.56,
            color: AppColors.primaryBlue,
          ),
          Positioned(
            right: size * 0.18,
            top: size * 0.18,
            child: Container(
              width: size * 0.18,
              height: size * 0.18,
              decoration: const BoxDecoration(
                color: AppColors.accentCyan,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
