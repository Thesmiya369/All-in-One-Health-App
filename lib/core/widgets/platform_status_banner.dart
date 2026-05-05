import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class PlatformStatusBanner extends StatelessWidget {
  const PlatformStatusBanner({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final platform = _platformLabel();
    final bluetooth = _isMobile() ? 'Bluetooth: Enabled' : 'Bluetooth: Unavailable';
    final health = _healthLabel();
    final background = _isMobile() ? 'Background Sync: Enabled' : 'Background Sync: Disabled';

    final content = compact
        ? Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _StatusChip(label: 'Platform: $platform'),
              _StatusChip(label: health),
              _StatusChip(label: bluetooth),
              _StatusChip(label: background),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Platform Status', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Platform: $platform', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700)),
              Text(health, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700)),
              Text(bluetooth, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700)),
              Text(background, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700)),
            ],
          );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sage200),
      ),
      child: content,
    );
  }

  String _platformLabel() {
    if (kIsWeb) return 'Web';
    if (defaultTargetPlatform == TargetPlatform.android) return 'Android';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'iOS';
    if (defaultTargetPlatform == TargetPlatform.windows) return 'Windows';
    if (defaultTargetPlatform == TargetPlatform.macOS) return 'macOS';
    if (defaultTargetPlatform == TargetPlatform.linux) return 'Linux';
    return 'Unknown';
  }

  String _healthLabel() {
    if (kIsWeb) return 'Health: Unavailable';
    if (defaultTargetPlatform == TargetPlatform.android) return 'Health: Health Connect / Google Fit';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'Health: HealthKit';
    return 'Health: Unavailable';
  }

  bool _isMobile() {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700),
      ),
    );
  }
}
