import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/core/widgets/cards/primary_background.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_words_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_score_store.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_sync.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/word_rain/word_rain_emblem.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

class WordRainStartPage extends StatefulWidget {
  const WordRainStartPage({super.key});

  @override
  State<WordRainStartPage> createState() => WordRainStartPageState();
}

class WordRainStartPageState extends State<WordRainStartPage> {
  final WordRainScoreStore scoreStore = WordRainScoreStore(preferences: sl());
  late WordRainLevel level = scoreStore.lastLevel();
  late Future<List<WordRainWord>> wordsFuture = sl<WordRainWordsSource>().load();

  @override
  void initState() {
    super.initState();
    syncWithServer();
  }

  /// --- Methods ---

  /// Gets the words admins edited, sends games played offline and takes bests
  /// set on other devices.
  Future<void> syncWithServer() async {
    final wordsChanged = await sl<WordRainWordsSource>().refresh();
    if (wordsChanged && mounted) {
      setState(() {
        wordsFuture = sl<WordRainWordsSource>().load();
      });
    }
    if (!sl.isRegistered<WordRainSync>()) return;
    final sync = sl<WordRainSync>();
    await sync.flush();
    final changed = await sync.syncBests(scoreStore);
    if (changed && mounted) setState(() {});
  }

  int wordCount(List<WordRainWord> words, WordRainLevel level) =>
      words.where(level.includes).length;

  /// The saved level may have no words left after an admin edit: take the first one that has.
  void ensurePlayableLevel(List<WordRainWord> words) {
    if (wordCount(words, level) > 0) return;
    for (final value in WordRainLevel.values) {
      if (wordCount(words, value) > 0) {
        level = value;
        return;
      }
    }
  }

  void selectLevel(WordRainLevel value) {
    setState(() => level = value);
    scoreStore.saveLevel(value);
  }

  Future<void> start() async {
    await context.push(wordRainPlayRoute, extra: level);
    // Back from a game: the best score may have changed.
    if (mounted) setState(() {});
  }

  void retry() => setState(() {
        wordsFuture = sl<WordRainWordsSource>().load();
      });

  /// --- Widgets ---

  Widget rule(BuildContext context, IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12), borderRadius: Style.border10),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text.tr(), style: Style.small3w5(context))),
          ],
        ),
      );

  Widget get rules => PrimaryBox(
        isTappable: false,
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How to play'.tr(), style: Style.bodyw7(context)),
            const SizedBox(height: 6),
            rule(context, Icons.menu_book_rounded, 'Read the meaning at the bottom'),
            rule(context, Icons.touch_app_rounded, 'Tap the matching word before it lands'),
            rule(context, Icons.favorite_rounded, 'Wrong taps and missed words cost a life'),
          ],
        ),
      );

  Widget levelChip(BuildContext context, WordRainLevel value, int count) {
    final selected = value == level;
    return Expanded(
      child: GestureDetector(
        onTap: count == 0 ? null : () => selectLevel(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : context.cs.surface,
            borderRadius: Style.border14,
            border: Border.all(color: selected ? AppColors.primary : AppColors.gray200),
          ),
          child: Column(
            children: [
              Text(value.label.tr(),
                  style: Style.bodyw7(context).copyWith(color: selected ? Colors.white : null)),
              const SizedBox(height: 2),
              Text('{} words'.tr(args: ['$count']),
                  style: Style.small2w4(context,
                      color: selected ? TextColorRole.whiteColor : TextColorRole.greyColor)),
            ],
          ),
        ),
      ),
    );
  }

  Widget levels(BuildContext context, List<WordRainWord> words) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('Level'.tr(), style: Style.bodyw7(context)),
          ),
          const SizedBox(height: 8),
          Row(children: [
            for (final value in WordRainLevel.values)
              levelChip(context, value, wordCount(words, value))
          ]),
        ],
      );

  Widget get bestScore => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events_rounded, size: 20, color: AppColors.warning),
          const SizedBox(width: 6),
          Text('${'Best score'.tr()}: ${scoreStore.bestScore(level)}',
              style: Style.small3w5(context, color: TextColorRole.greyColor)),
        ],
      );

  Widget content(BuildContext context, List<WordRainWord> words) => Column(
        children: [
          const SizedBox(height: 8),
          const WordRainEmblem(size: 112),
          const SizedBox(height: 16),
          Text('Word Rain'.tr(), style: Style.headline5w7(context)),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
                'Words fall from the sky. Tap the one that matches the meaning before it lands.'
                    .tr(),
                textAlign: TextAlign.center,
                style: Style.small3w4(context, color: TextColorRole.greyColor)),
          ),
          const SizedBox(height: 20),
          rules,
          const SizedBox(height: 20),
          levels(context, words),
          const SizedBox(height: 20),
          bestScore,
          const SizedBox(height: 12),
          Button.primary(
              onTap: start, isAvialable: wordCount(words, level) > 0, text: 'Play now'.tr()),
          const SizedBox(height: 16),
        ],
      );

  Widget get error => Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 120),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load words'.tr(), style: Style.bodyw5(context)),
              const SizedBox(height: 12),
              Button.border(onTap: retry, text: 'Try again'.tr()),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.cs.surface,
        body: PrimaryBackground(
          title: 'Word Rain'.tr(),
          isScrollable: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: FutureBuilder<List<WordRainWord>>(
              future: wordsFuture,
              builder: (context, snapshot) {
                // While a retry runs the snapshot still holds the previous error.
                final isWaiting = snapshot.connectionState != ConnectionState.done;
                if (snapshot.hasError && !isWaiting) return error;
                final words = snapshot.data;
                if (words == null) {
                  return const Padding(
                      padding: EdgeInsets.only(top: 160),
                      child: Center(child: CircularProgressIndicator()));
                }
                ensurePlayableLevel(words);
                return content(context, words);
              },
            ),
          ),
        ),
      );
}
