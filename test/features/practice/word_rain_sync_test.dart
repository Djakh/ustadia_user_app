import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_session.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_score_store.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_sync.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_result_page.dart';

/// A backend that answers with [respond]; it throws [DioException]s like Dio does.
class FakeBackend {
  final List<Map<String, dynamic>> posted = [];
  FutureOr<Map<String, dynamic>> Function(RequestOptions options) respond = (_) => {};

  Dio get dio {
    final dio = Dio(BaseOptions(baseUrl: 'https://dev.backend.ustadia.com'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      if (options.method == 'POST') posted.add(Map.of(options.data as Map<String, dynamic>));
      try {
        handler.resolve(Response<Map<String, dynamic>>(
            requestOptions: options, statusCode: 200, data: await respond(options)));
      } on DioException catch (error) {
        handler.reject(error);
      }
    }));
    return dio;
  }
}

DioException httpError(RequestOptions options, int status) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status));

DioException offline(RequestOptions options) =>
    DioException(requestOptions: options, type: DioExceptionType.connectionError);

Map<String, dynamic> accepted(Map<String, dynamic> body) => {
      'sessionId': 'server-${body['clientSessionId']}',
      'level': body['level'],
      'score': body['score'],
      'xpAwarded': (body['correct'] as int) * 2,
      'bestScore': body['score'],
      'isNewBest': true,
      'dailyXp': {'earned': (body['correct'] as int) * 2, 'cap': 100},
    };

WordRainResult result({int score = 145, int correct = 8}) => WordRainResult(
    level: WordRainLevel.a1,
    score: score,
    correct: correct,
    mistakes: 1,
    missed: 2,
    bestCombo: 5,
    stage: 2,
    elapsedSeconds: 95,
    reviewWords: [WordRainWord(text: 'loose', definition: 'not tight')]);

void main() {
  late FakeBackend backend;
  late SharedPreferences preferences;
  late bool signedIn;
  late WordRainSync sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    backend = FakeBackend();
    signedIn = true;
    sync = WordRainSync(
        remote: WordRainRemoteDataSource(dio: backend.dio),
        preferences: preferences,
        isSignedIn: () => signedIn);
  });

  test('a finished game is sent with a session id and its review words', () async {
    backend.respond = (options) => accepted(options.data as Map<String, dynamic>);

    final report = await sync.report(result());

    expect(report.status, WordRainReportStatus.sent);
    expect(report.submission!.xpAwarded, 16);
    expect(report.submission!.isNewBest, isTrue);
    expect(sync.pending(), isEmpty);
    final body = backend.posted.single;
    expect(body['clientSessionId'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(body, containsPair('level', 'a1'));
    expect(body, containsPair('reviewWords', ['loose']));
  });

  test('games played offline wait and are sent oldest first, each once', () async {
    backend.respond = (options) => throw offline(options);
    expect((await sync.report(result(score: 100, correct: 6))).status, WordRainReportStatus.offline);
    expect((await sync.report(result(score: 120, correct: 7))).status, WordRainReportStatus.offline);
    expect(sync.pending().map((upload) => upload.score), [100, 120]);
    final ids = sync.pending().map((upload) => upload.clientSessionId).toList();

    backend.posted.clear();
    backend.respond = (options) => accepted(options.data as Map<String, dynamic>);
    final sent = await sync.flush();

    expect(backend.posted.map((body) => body['clientSessionId']), ids);
    expect(sent.keys, ids);
    expect(sync.pending(), isEmpty);
  });

  test('a game the backend refuses is dropped; a server error keeps it', () async {
    backend.respond = (options) => throw httpError(options, 400);
    expect((await sync.report(result())).status, WordRainReportStatus.notCounted);
    expect(sync.pending(), isEmpty);

    backend.respond = (options) => throw httpError(options, 500);
    expect((await sync.report(result())).status, WordRainReportStatus.later);
    expect(sync.pending(), hasLength(1));
  });

  test('online but the backend has no Word Rain yet: the game waits, not "offline"', () async {
    backend.respond = (options) => throw httpError(options, 404);
    expect((await sync.report(result())).status, WordRainReportStatus.later);
    expect(sync.pending(), hasLength(1));

    // Once the backend has it, the waiting game goes up and earns its XP.
    backend.respond = (options) => accepted(options.data as Map<String, dynamic>);
    final report = await sync.report(result(score: 160, correct: 9));
    expect(report.status, WordRainReportStatus.sent);
    expect(backend.posted.map((body) => body['score']), [145, 145, 160]);
    expect(sync.pending(), isEmpty);
  });

  test('a timeout without an answer counts as offline', () async {
    backend.respond = (options) =>
        throw DioException(requestOptions: options, type: DioExceptionType.receiveTimeout);
    expect((await sync.report(result())).status, WordRainReportStatus.offline);
  });

  test('nothing is sent while signed out', () async {
    signedIn = false;
    backend.respond = (options) => accepted(options.data as Map<String, dynamic>);
    expect((await sync.report(result())).status, WordRainReportStatus.later);
    expect(backend.posted, isEmpty);
    expect(sync.pending(), hasLength(1));
  });

  test('the queue keeps only the newest games', () async {
    backend.respond = (options) => throw offline(options);
    for (var game = 0; game < WordRainSync.maxPending + 5; game++) {
      await sync.report(result(score: 100 + game, correct: 6));
    }
    final scores = sync.pending().map((upload) => upload.score);
    expect(scores, hasLength(WordRainSync.maxPending));
    expect(scores.first, 105);
  });

  test('bests from the backend raise the local ones without lowering any', () async {
    final store = WordRainScoreStore(preferences: preferences);
    await store.submit(WordRainLevel.a1, 200);
    backend.respond = (_) => {
          'bests': {'a1': 150, 'a2': 0, 'b1': 90, 'mixed': 0},
          'gamesPlayed': 4,
          'dailyXp': {'earned': 0, 'cap': 100},
        };

    expect(await sync.syncBests(store), isTrue);
    expect(store.bestScore(WordRainLevel.a1), 200);
    expect(store.bestScore(WordRainLevel.b1), 90);
    expect(await sync.syncBests(store), isFalse);
  });

  group('result page', () {
    Future<void> pumpResult(WidgetTester tester, Future<WordRainReport>? submission,
        {bool isNewBest = true}) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final params = WordRainResultParams(
          result: result(), bestScore: 145, isNewBest: isNewBest, submission: submission);
      await tester.pumpWidget(MaterialApp.router(
          routerConfig: GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => WordRainResultPage(params: params)),
      ])));
      await tester.pump(const Duration(seconds: 1));
    }

    WordRainReport submission(
            {int xp = 16, int best = 145, bool isNewBest = true, int earned = 16}) =>
        WordRainReport(
            WordRainReportStatus.sent,
            WordRainSubmission(
                xpAwarded: xp,
                bestScore: best,
                isNewBest: isNewBest,
                dailyXpEarned: earned,
                dailyXpCap: 100));

    testWidgets('shows the XP earned', (tester) async {
      await pumpResult(tester, Future.value(submission()));
      expect(find.text('+16 XP'), findsOneWidget);
    });

    testWidgets('says when the daily XP is used up', (tester) async {
      await pumpResult(tester, Future.value(submission(xp: 0, earned: 100)));
      expect(find.text('Daily Word Rain XP limit reached'), findsOneWidget);
    });

    testWidgets('says XP comes when online only when there is no connection', (tester) async {
      await pumpResult(tester, Future.value(const WordRainReport(WordRainReportStatus.offline)));
      expect(find.text('XP will be added when you are online'), findsOneWidget);
    });

    testWidgets('online but the backend could not take it: XP comes later', (tester) async {
      await pumpResult(tester, Future.value(const WordRainReport(WordRainReportStatus.later)));
      expect(find.text('XP will be added later'), findsOneWidget);
      expect(find.text('XP will be added when you are online'), findsNothing);
    });

    testWidgets('a refused game shows no XP note', (tester) async {
      await pumpResult(tester, Future.value(const WordRainReport(WordRainReportStatus.notCounted)));
      expect(find.textContaining('XP will be added'), findsNothing);
    });

    testWidgets('a better best from another device replaces the badge and the best score',
        (tester) async {
      await pumpResult(tester, Future.value(submission(best: 300, isNewBest: false)));
      expect(find.text('New best!'), findsNothing);
      expect(find.text('300'), findsOneWidget);
    });
  });
}
