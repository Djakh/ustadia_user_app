import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';

/// "6.5" on green.
class WritingMockBandBadge extends StatelessWidget {
  final double band;

  const WritingMockBandBadge({super.key, required this.band});

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: Style.border8),
      child: Text(band.toStringAsFixed(1),
          style: Style.small3w7(context, color: TextColorRole.whiteColor)));
}
