import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AlertCard extends StatelessWidget {
  final String text;
  final AlertType type;

  const AlertCard({super.key, required this.text, required this.type});

  @override
  Widget build(BuildContext context) {
    Color background;
    Color border;
    Color textColor;

    switch (type) {
      case AlertType.warning:
        background = const Color(0xFFFFF7ED);
        border = const Color(0xFFFED7AA);
        textColor = AppColors.warning;
        break;
      case AlertType.info:
        background = const Color(0xFFEFF6FF);
        border = const Color(0xFFBFDBFE);
        textColor = AppColors.info;
        break;
      case AlertType.success:
        background = AppColors.sage50;
        border = AppColors.sage200;
        textColor = AppColors.sage700;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: textColor)),
    );
  }
}

enum AlertType { warning, info, success }
