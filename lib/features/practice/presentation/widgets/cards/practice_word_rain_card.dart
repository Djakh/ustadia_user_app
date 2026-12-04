import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/word_rain/word_rain_emblem.dart';
import 'package:ustadia_user_app/router.dart';

/// Word Rain entry in Practice, in the same tile layout as the Word Forge card.
class PracticeWordRainCard extends StatelessWidget {
  const PracticeWordRainCard({super.key});

  Widget pill(BuildContext context, String text, {required bool filled}) => Container(
        padding: filled
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 7)
            : const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : WordRainEmblem.sky.withValues(alpha: 0.14),
          borderRadius: filled ? Style.border32 : Style.border6,
        ),
        child: Text(text,
            style: Style.small3w4(context).copyWith(
                color: filled ? Colors.white : const Color(0xFF0284C7),
                fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) => PrimaryBox(
        onTap: () => context.push(wordRainRoute),
        child: Row(
          children: [
            const WordRainEmblem(size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text('Word Rain'.tr(), style: Style.body2w5(context))),
                      const SizedBox(width: 6),
                      pill(context, 'New'.tr(), filled: false),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Catch the right word before it hits the ground'.tr(),
                      style: Style.small3w4(context, color: TextColorRole.greyColor)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            pill(context, 'Play now'.tr(), filled: true),
          ],
        ),
      );
}
