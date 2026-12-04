import 'dart:async';
import 'dart:math' as math;

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_words_source.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_score_store.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_sync.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_result_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/word_rain/word_rain_emblem.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

class WordRainPlayPage extends StatefulWidget {
  final WordRainLevel level;

  /// Speaks a word after a correct answer. Defaults to device TTS; tests pass
  /// a fake because TTS needs a platform channel.
  final Future<void> Function(String word)? speak;

  const WordRainPlayPage({super.key, required this.level, this.speak});

  @override
  State<WordRainPlayPage> createState() => WordRainPlayPageState();
}

class WordRainPlayPageState extends State<WordRainPlayPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const dropHeight = 50.0;
  static const groundHeight = 26.0;
  static const background = [Color(0xFFE0F2FE), Color(0xFFF0FDF4)];

  final WordRainScoreStore scoreStore = WordRainScoreStore(preferences: sl());
  late final Ticker ticker = createTicker(onTick);
  FlutterTts? tts;

  WordRainEngine? engine;
  Object? loadError;
  Duration? lastElapsed;
  bool showPause = false;
  bool finishing = false;
  late bool soundOn = scoreStore.isSoundOn();

  int lastMissed = 0;
  int pointsKey = 0;
  int shakeKey = 0;
  Offset? pointsOffset;

  /// --- Life cycle ---

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    startGame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    tts?.stop().catchError((_) => null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) pause();
  }

  /// --- Methods ---

  Future<void> startGame() async {
    try {
      final words = await sl<WordRainWordsSource>().load();
      if (!mounted) return;
      setState(() {
        engine = WordRainEngine(bank: words, level: widget.level);
        loadError = null;
        showPause = false;
        finishing = false;
        lastMissed = 0;
        lastElapsed = null;
      });
      if (!ticker.isActive) ticker.start();
    } catch (error) {
      if (mounted) setState(() => loadError = error);
    }
  }

  void onTick(Duration elapsed) {
    final game = engine;
    if (game == null) return;
    final previous = lastElapsed;
    lastElapsed = elapsed;
    if (previous == null) return;
    // Clamp: a dropped frame or a resume must not teleport the words.
    final dt = math.min(0.05, (elapsed - previous).inMicroseconds / Duration.microsecondsPerSecond);
    game.tick(dt);
    if (game.missed > lastMissed) {
      lastMissed = game.missed;
      shakeKey++;
      HapticFeedback.mediumImpact();
    }
    if (game.isGameOver) {
      finish(game);
      return;
    }
    setState(() {});
  }

  Future<void> finish(WordRainEngine game) async {
    if (finishing) return;
    finishing = true;
    ticker.stop();
    final result = game.result;
    final isNewBest = await scoreStore.submit(widget.level, result.score);
    // XP and the server best arrive on the result page; offline games wait in a queue.
    final submission = sl.isRegistered<WordRainSync>() ? sl<WordRainSync>().report(result) : null;
    if (!mounted) return;
    context.pushReplacement(wordRainResultRoute,
        extra: WordRainResultParams(
            result: result,
            bestScore: scoreStore.bestScore(widget.level),
            isNewBest: isNewBest,
            submission: submission));
  }

  void onDropTap(WordRainDrop drop, Offset center) {
    final game = engine;
    if (game == null) return;
    switch (game.tap(drop.id)) {
      case WordRainTapOutcome.correct:
        HapticFeedback.lightImpact();
        pointsKey++;
        pointsOffset = center;
        speak(drop.word.text);
      case WordRainTapOutcome.wrong:
        HapticFeedback.mediumImpact();
        shakeKey++;
      case WordRainTapOutcome.ignored:
        return;
    }
    setState(() {});
  }

  Future<void> speak(String word) async {
    if (!soundOn) return;
    try {
      final custom = widget.speak;
      if (custom != null) return await custom(word);
      final voice = tts ??= await createTts();
      await voice.stop();
      await voice.speak(word);
    } catch (_) {
      // Pronunciation is a bonus; the game goes on without it.
    }
  }

  Future<FlutterTts> createTts() async {
    final voice = FlutterTts();
    await voice.setLanguage('en-US');
    await voice.setSpeechRate(0.45);
    return voice;
  }

  void toggleSound() {
    setState(() => soundOn = !soundOn);
    scoreStore.setSoundOn(soundOn);
  }

  void pause() {
    final game = engine;
    if (game == null || game.isGameOver || finishing || showPause) return;
    game.paused = true;
    if (mounted) setState(() => showPause = true);
  }

  void resume() {
    engine?.paused = false;
    lastElapsed = null;
    setState(() => showPause = false);
  }

  void restart() {
    ticker.stop();
    startGame();
  }

  void quit() => context.pop();

  /// --- Widgets ---

  Widget circleButton({required IconData icon, required VoidCallback onTap}) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
              width: 40, height: 40, child: Icon(icon, size: 22, color: AppColors.gray700)),
        ),
      );

  Widget shake({required int key, required Widget child, double distance = 6}) =>
      TweenAnimationBuilder<double>(
        key: ValueKey('shake-$key'),
        tween: Tween(begin: key == 0 ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 420),
        builder: (context, t, child) => Transform.translate(
            offset: Offset(math.sin(t * math.pi * 6) * distance * (1 - t), 0), child: child),
        child: child,
      );

  Widget hearts(WordRainEngine game) => shake(
        key: shakeKey,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < game.config.lives; index++)
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                      index < game.lives ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      key: ValueKey('heart-$index-${index < game.lives}'),
                      size: 22,
                      color: index < game.lives ? AppColors.error : AppColors.gray300),
                ),
              ),
          ],
        ),
      );

  Widget pill(String text, {required Color color, IconData? icon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration:
            BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: Style.border32),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
            Text(text,
                style: Style.small3w4(context).copyWith(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      );

  Widget hud(WordRainEngine game) {
    final perStage = game.config.correctPerStage;
    final stageProgress = (game.correct % perStage) / perStage;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              circleButton(icon: Icons.pause_rounded, onTap: pause),
              const SizedBox(width: 8),
              circleButton(
                  icon: soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  onTap: toggleSound),
              Expanded(
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Text('${game.score}',
                          key: ValueKey(game.score), style: Style.headline5w7(context)),
                    ),
                    Text('Score'.tr(),
                        style: Style.small2w4(context, color: TextColorRole.greyColor)),
                  ],
                ),
              ),
              hearts(game),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              pill('Stage {}'.tr(args: ['${game.stage}']),
                  color: const Color(0xFF0284C7), icon: Icons.speed_rounded),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: Style.border4,
                  child: LinearProgressIndicator(
                    value: stageProgress,
                    minHeight: 6,
                    backgroundColor: Colors.white,
                    valueColor: const AlwaysStoppedAnimation(WordRainEmblem.sky),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedOpacity(
                opacity: game.combo >= 2 ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: pill('${'Combo'.tr()} x${math.max(game.combo, 2)}',
                    color: AppColors.warning, icon: Icons.local_fire_department_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget dropCard(WordRainDrop drop, double width) {
    final state = drop.state;
    final Color fill;
    final Color border;
    final Color text;
    switch (state) {
      case WordRainDropState.correct:
        fill = AppColors.primary;
        border = AppColors.primary;
        text = Colors.white;
      case WordRainDropState.wrong:
        fill = AppColors.error.withValues(alpha: 0.1);
        border = AppColors.error;
        text = AppColors.error;
      case WordRainDropState.missed:
        fill = AppColors.greenE7;
        border = AppColors.primary;
        text = AppColors.green3B;
      case WordRainDropState.falling:
      case WordRainDropState.faded:
        fill = Colors.white;
        border = Colors.white;
        text = AppColors.gray900;
    }
    final icon = switch (state) {
      WordRainDropState.correct || WordRainDropState.missed => Icons.check_circle_rounded,
      WordRainDropState.wrong => Icons.cancel_rounded,
      _ => Icons.water_drop_rounded,
    };
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: width,
      height: dropHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: Style.border16,
        border: Border.all(color: border, width: 1.5),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0369A1).withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Icon(icon,
              size: 16,
              color: state == WordRainDropState.falling || state == WordRainDropState.faded
                  ? WordRainEmblem.sky
                  : text),
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(drop.word.text, style: Style.bodyw7(context).copyWith(color: text)),
            ),
          ),
        ],
      ),
    );
    final animated = AnimatedScale(
      scale: state == WordRainDropState.correct ? 1.12 : 1,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: state == WordRainDropState.faded ? 0 : 1,
        duration: const Duration(milliseconds: 220),
        child: card,
      ),
    );
    if (state == WordRainDropState.wrong) return shake(key: drop.id + 1, child: animated);
    return animated;
  }

  Widget missedLabel() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: Style.border6),
        child: Text('Correct answer'.tr(),
            style:
                Style.small2w4(context).copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
      );

  Widget playArea(WordRainEngine game) => LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fallHeight = math.max(0.0, constraints.maxHeight - groundHeight - dropHeight);
        final laneWidth = width / game.config.lanes;
        final dropWidth = laneWidth - 14;
        return ClipRect(
          child: Stack(
            children: [
              ...decorations(width, constraints.maxHeight),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: groundHeight,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.25),
                          AppColors.primary.withValues(alpha: 0.45)
                        ]),
                    border: Border(
                        top: BorderSide(color: AppColors.primary.withValues(alpha: 0.6), width: 2)),
                  ),
                ),
              ),
              for (final drop in game.drops)
                Positioned(
                  key: ValueKey('drop-${drop.id}'),
                  left: drop.lane * laneWidth + 7,
                  top: drop.y * fallHeight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: drop.isFalling
                        ? (_) => onDropTap(drop,
                            Offset(drop.lane * laneWidth + laneWidth / 2, drop.y * fallHeight))
                        : null,
                    child: dropCard(drop, dropWidth),
                  ),
                ),
              for (final drop in game.drops)
                if (drop.state == WordRainDropState.missed)
                  Positioned(
                      left: drop.lane * laneWidth + 7,
                      top: math.max(0, drop.y * fallHeight - 24),
                      child: missedLabel()),
              if (pointsOffset != null && pointsKey > 0) floatingPoints(game),
              if (game.phase == WordRainPhase.ready) readyOverlay(game),
            ],
          ),
        );
      });

  List<Widget> decorations(double width, double height) => [
        for (final (x, y, size) in [(0.08, 0.1, 70.0), (0.7, 0.04, 90.0), (0.45, 0.38, 60.0)])
          Positioned(
            left: width * x,
            top: height * y,
            child:
                Icon(Icons.cloud_rounded, size: size, color: Colors.white.withValues(alpha: 0.7)),
          ),
      ];

  Widget floatingPoints(WordRainEngine game) {
    final offset = pointsOffset!;
    return Positioned(
      left: offset.dx - 40,
      top: offset.dy - 10,
      width: 80,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          key: ValueKey('points-$pointsKey'),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          builder: (context, t, child) => Opacity(
              opacity: (1 - t).clamp(0, 1),
              child: Transform.translate(offset: Offset(0, -46 * t), child: child)),
          child: Text('+${game.lastPoints}',
              textAlign: TextAlign.center,
              style: Style.headline2w7(context).copyWith(color: AppColors.primary)),
        ),
      ),
    );
  }

  Widget readyOverlay(WordRainEngine game) => Positioned.fill(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Get ready'.tr(), style: Style.body2w6(context)),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Container(
                  key: ValueKey(game.readyCountdown),
                  width: 96,
                  height: 96,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: WordRainEmblem.sky.withValues(alpha: 0.3), blurRadius: 24)
                    ],
                  ),
                  child: Text('${math.max(1, game.readyCountdown)}',
                      style: Style.headline2w7(context).copyWith(color: AppColors.primary)),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text('Tap the matching word before it lands'.tr(),
                    textAlign: TextAlign.center,
                    style: Style.small3w4(context, color: TextColorRole.greyColor)),
              ),
            ],
          ),
        ),
      );

  Widget definitionPanel(WordRainEngine game) {
    final word = game.target;
    return Container(
      width: double.infinity,
      height: 142,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: Style.border24,
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0369A1).withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 6))
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: word == null
            ? const SizedBox(key: ValueKey('empty'))
            : Column(
                key: ValueKey('definition-${game.round}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Find the word that means'.tr(),
                            style: Style.small3w4(context, color: TextColorRole.greyColor)),
                      ),
                      if (word.partOfSpeech.isNotEmpty)
                        pill(word.partOfSpeech, color: const Color(0xFF0284C7)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // The panel has a fixed height, so the play area never resizes
                  // between rounds; long definitions shrink to fit instead.
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: AutoSizeText(word.definition,
                          maxLines: 3, minFontSize: 13, style: Style.body3w7(context)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget pauseOverlay() => Positioned.fill(
        child: Container(
          color: Colors.black.withValues(alpha: 0.45),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(32),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Style.border24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WordRainEmblem(size: 64),
                const SizedBox(height: 12),
                Text('Paused'.tr(), style: Style.headline2w7(context)),
                const SizedBox(height: 20),
                Button.primary(onTap: resume, text: 'Resume'.tr()),
                const SizedBox(height: 10),
                Button.border(onTap: restart, text: 'Restart'.tr()),
                const SizedBox(height: 4),
                TextButton(
                    onPressed: quit,
                    child: Text('Quit'.tr(),
                        style: Style.bodyw6(context).copyWith(color: AppColors.error))),
              ],
            ),
          ),
        ),
      );

  Widget get errorView => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Could not load words'.tr(), style: Style.bodyw5(context)),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Button.border(onTap: startGame, text: 'Try again'.tr()),
            ),
            TextButton(onPressed: quit, child: Text('Quit'.tr())),
          ],
        ),
      );

  Widget gameView(WordRainEngine game) => Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                hud(game),
                Expanded(child: playArea(game)),
                definitionPanel(game),
              ],
            ),
          ),
          if (showPause) pauseOverlay(),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final current = engine;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (current == null || loadError != null) return quit();
        showPause ? resume() : pause();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: background)),
          child: loadError != null
              ? errorView
              : current == null
                  ? const Center(child: CircularProgressIndicator())
                  : gameView(current),
        ),
      ),
    );
  }
}
