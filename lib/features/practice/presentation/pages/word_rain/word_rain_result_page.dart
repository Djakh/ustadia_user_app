import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/core/widgets/cards/primary_background.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/word_rain/word_rain_emblem.dart';
import 'package:ustadia_user_app/router.dart';

class WordRainResultParams {
  final WordRainResult result;
  final int bestScore;
  final bool isNewBest;

  const WordRainResultParams(
      {required this.result, required this.bestScore, required this.isNewBest});
}

class WordRainResultPage extends StatelessWidget {
  final WordRainResultParams params;

  const WordRainResultPage({super.key, required this.params});

  WordRainResult get result => params.result;

  String get headline {
    if (result.correct == 0) return 'Keep practicing';
    if (result.accuracy >= 0.8) return 'Excellent!';
    if (result.accuracy >= 0.5) return 'Good job!';
    return 'Nice try!';
  }

  /// --- Methods ---

  void playAgain(BuildContext context) =>
      context.pushReplacement(wordRainPlayRoute, extra: result.level);

  void done(BuildContext context) => context.pop();

  /// --- Widgets ---

  Widget newBestBadge(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.15), borderRadius: Style.border32),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, size: 18, color: AppColors.warning),
            const SizedBox(width: 6),
            Text('New best!'.tr(),
                style: Style.small3w4(context)
                    .copyWith(color: const Color(0xFFB45309), fontWeight: FontWeight.w700)),
          ],
        ),
      );

  Widget scoreBlock(BuildContext context) => Column(
        children: [
          const WordRainEmblem(size: 88),
          const SizedBox(height: 14),
          if (params.isNewBest) ...[newBestBadge(context), const SizedBox(height: 10)],
          Text(headline.tr(), style: Style.body2w6(context, color: TextColorRole.greyColor)),
          const SizedBox(height: 4),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: result.score),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text('$value',
                style: Style.headline7w7(context).copyWith(color: AppColors.primary)),
          ),
          Text('points'.tr(), style: Style.small3w4(context, color: TextColorRole.greyColor)),
        ],
      );

  Widget statTile(BuildContext context, IconData icon, Color color, String value, String label) =>
      Expanded(
        child: PrimaryBox(
          isTappable: false,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(value, style: Style.body2w7(context)),
              const SizedBox(height: 2),
              Text(label.tr(),
                  textAlign: TextAlign.center,
                  style: Style.small2w4(context, color: TextColorRole.greyColor)),
            ],
          ),
        ),
      );

  Widget stats(BuildContext context) => Column(
        children: [
          Row(children: [
            statTile(context, Icons.check_circle_rounded, AppColors.primary, '${result.correct}',
                'Correct'),
            const SizedBox(width: 10),
            statTile(context, Icons.track_changes_rounded, WordRainEmblem.sky,
                '${(result.accuracy * 100).round()}%', 'Accuracy'),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            statTile(context, Icons.local_fire_department_rounded, AppColors.warning,
                'x${result.bestCombo}', 'Best combo'),
            const SizedBox(width: 10),
            statTile(context, Icons.emoji_events_rounded, const Color(0xFFB45309),
                '${params.bestScore}', 'Best score'),
          ]),
        ],
      );

  Widget reviewCard(BuildContext context, WordRainWord word) => PrimaryBox(
        isTappable: false,
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(child: Text(word.text, style: Style.body2w7(context))),
                if (word.partOfSpeech.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(word.partOfSpeech,
                      style: Style.small2w4(context, color: TextColorRole.greyColor)),
                ],
                const Spacer(),
                if (word.cefr.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration:
                        BoxDecoration(color: WordRainEmblem.skyLight, borderRadius: Style.border6),
                    child: Text(word.cefr,
                        style: Style.small2w4(context)
                            .copyWith(color: const Color(0xFF0284C7), fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(word.definition, style: Style.small3w5(context)),
            if (word.examples.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(word.examples.first,
                  style: Style.small3w4(context, color: TextColorRole.greyColor)
                      .copyWith(fontStyle: FontStyle.italic)),
            ],
          ],
        ),
      );

  Widget review(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Words to review'.tr(), style: Style.bodyw7(context)),
          const SizedBox(height: 8),
          for (final word in result.reviewWords) ...[
            reviewCard(context, word),
            const SizedBox(height: 8),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.cs.surface,
        body: PrimaryBackground(
          title: 'Word Rain'.tr(),
          isScrollable: true,
          onBack: () => done(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                scoreBlock(context),
                const SizedBox(height: 20),
                stats(context),
                const SizedBox(height: 20),
                if (result.reviewWords.isNotEmpty) ...[review(context), const SizedBox(height: 12)],
                Button.primary(onTap: () => playAgain(context), text: 'Play again'.tr()),
                const SizedBox(height: 10),
                Button.border(onTap: () => done(context), text: 'Done'.tr()),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      );
}
