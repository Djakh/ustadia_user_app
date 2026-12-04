import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_words_source.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_play_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_result_page.dart';
import 'package:ustadia_user_app/injection_container.dart';

void main() {
  final spoken = <String>[];

  setUp(() async {
    spoken.clear();
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    sl.registerSingleton<SharedPreferences>(await SharedPreferences.getInstance());
    sl.registerSingleton<WordRainWordsSource>(WordRainWordsSource());
  });

  tearDown(() => sl.reset());

  Future<WordRainPlayPageState> pumpGame(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // Asset loading needs real async; afterwards the page gets the cached list.
    await tester.runAsync(() => sl<WordRainWordsSource>().load());
    await tester.pumpWidget(MaterialApp(
        home: WordRainPlayPage(level: WordRainLevel.a1, speak: (word) async => spoken.add(word))));
    // The cached future completes on the real event loop: let it run once.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    return tester.state<WordRainPlayPageState>(find.byType(WordRainPlayPage));
  }

  /// The game clamps each frame to 50 ms, so time is advanced frame by frame.
  Future<void> advance(WidgetTester tester, Duration duration) async {
    final frames = duration.inMilliseconds ~/ 16;
    for (var frame = 0; frame < frames; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('counts down, shows the definition and scores a correct tap', (tester) async {
    final state = await pumpGame(tester);
    expect(state.engine, isNotNull);
    expect(find.text('Get ready'), findsOneWidget);

    await advance(tester, const Duration(milliseconds: 3200));
    final engine = state.engine!;
    expect(engine.phase, WordRainPhase.playing);
    expect(find.text(engine.target!.definition), findsOneWidget);

    // Let the words fall into view, then tap the right one.
    await advance(tester, const Duration(milliseconds: 2500));
    final targetText = engine.target!.text;
    await tester.tap(find.text(targetText));
    await tester.pump();

    expect(engine.correct, 1);
    expect(engine.score, greaterThan(0));
    expect(spoken, [targetText]);
    expect(find.text('+${engine.lastPoints}'), findsOneWidget);
    await advance(tester, const Duration(milliseconds: 900));
  });

  testWidgets('result page shows the score, stats and words to review', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final words = await tester.runAsync(() => sl<WordRainWordsSource>().load());
    final result = WordRainResult(
        level: WordRainLevel.a1,
        score: 145,
        correct: 8,
        mistakes: 1,
        missed: 2,
        bestCombo: 5,
        stage: 2,
        elapsedSeconds: 95,
        reviewWords: words!.take(3).toList());

    final params = WordRainResultParams(result: result, bestScore: 145, isNewBest: true);
    await tester.pumpWidget(MaterialApp.router(
        routerConfig: GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => WordRainResultPage(params: params)),
    ])));
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.text('145'), findsNWidgets(2));
    expect(find.text('New best!'), findsOneWidget);
    expect(find.text('73%'), findsOneWidget);
    expect(find.text('x5'), findsOneWidget);
    expect(find.text(words.first.definition), findsOneWidget);
  });

  testWidgets('a wrong tap takes a life and the pause menu stops the rain', (tester) async {
    final state = await pumpGame(tester);
    await advance(tester, const Duration(milliseconds: 5700));
    final engine = state.engine!;
    final wrong = engine.drops.firstWhere((drop) => !drop.isTarget && drop.isFalling && drop.y > 0);

    await tester.tap(find.text(wrong.word.text));
    await tester.pump();
    expect(engine.lives, 2);
    expect(spoken, isEmpty);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    final y = engine.targetDrop!.y;
    await advance(tester, const Duration(milliseconds: 500));
    expect(engine.targetDrop!.y, y);

    await tester.tap(find.text('Resume'));
    await tester.pump();
    await advance(tester, const Duration(milliseconds: 300));
    expect(engine.targetDrop!.y, greaterThan(y));
  });
}
