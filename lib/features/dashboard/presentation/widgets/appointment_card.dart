import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/glass_card.dart';

class AppointmentCard extends StatelessWidget {
  final String title;
  final String date;
  final String time;
  final VoidCallback? onView;

  const AppointmentCard({
    super.key,
    required this.title,
    required this.date,
    required this.time,
    this.onView,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.event_note, color: AppColors.sage700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('$date - $time', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600)),
              ],
            ),
          ),
          TextButton(
            onPressed: onView,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.sage500,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('View'),
          )
        ],
      ),
    );
  }
}
