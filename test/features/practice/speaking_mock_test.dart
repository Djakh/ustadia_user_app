import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/features/learn/presentation/widgets/buttons/learn_speaking_mic_button.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/services/speaking_mock_audio.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_result_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_tests_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/speaking_mock/speaking_mock_task_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/ielts_mock/ielts_mock_result_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/ielts_mock/ielts_mock_tests_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/speaking_mock/speaking_mock_task_page.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

const _base = '/students/system-practice/ielts';
const _task = '$_base/tests/academic/21/1/parts/speaking/tasks/1';
const _ref = IeltsMockTaskRef(
    part: IeltsMockPart.speaking,
    seriesType: 'academic',
    seriesCode: '21',
    testNumber: 1,
    taskPart: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  setUpAll(() {
    EasyLocalization.logger.enableLevels = [];
    directory = Directory.systemTemp.createTempSync('speaking_mock');
    File('${directory.path}/answer.m4a').writeAsStringSync('audio');
  });
  tearDownAll(() => directory.deleteSync(recursive: true));
  tearDown(() => sl.reset());

  group('flow', () {
    test('Part 2 shows the whole cue card', () {
      final flow = SpeakingMockFlow.fromJson(const {
        'taskPart': 2,
        'timeAdvice': {'prepare': 60, 'encourage': 60, 'general': 90, 'stop': 120},
        'questions': [
          {'number': 1, 'topicIndex': 0, 'question': 'Describe a skill.', 'spoken': 'Now...'}
        ]
      }, task: const {
        'content': {
          'topics': [
            {'title': 'Describe a skill.', 'items': <String>[]},
            {
              'title': 'You should say:',
              'items': ['what it is']
            }
          ]
        }
      });
      expect(flow.cueCard, ['You should say:', '• what it is']);
      expect(flow.questions.single.topic, isNull);
      expect(flow.timing.prepare, 60);
      expect(flow.isDone, isFalse);
    });

    test('Part 1 groups the questions by topic', () {
      final flow = SpeakingMockFlow.fromJson(_Backend().flow, task: _Backend.task);
      expect(flow.cueCard, isEmpty);
      expect(flow.questions.map((question) => question.topic), ['Home', 'Reading']);
    });
  });

  testWidgets('list shows the parts and opens one', (tester) async {
    await _open(tester, _Backend(), _Audio(directory), speakingMockRoute);
    expect(find.text('Cambridge IELTS 21'), findsOneWidget);
    expect(find.text('5.5'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await _pumpRoute(tester);
    expect(find.text('Where do you live?'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('asks, records, shows the transcript and submits when all is answered',
      (tester) async {
    final backend = _Backend();
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    expect(find.text('Submit for checking'), findsNothing);

    await tester.tap(find.text('Listen to the question'));
    await tester.pump();
    expect(audio.asked, ['Where do you live?']);
    expect(find.text('The examiner is speaking...'), findsOneWidget);

    audio.finishAsking();
    await tester.pump();
    await tester.tap(find.byType(LearnSpeakingMicButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Keep talking...'), findsOneWidget);

    await _finishAnswer(tester);
    expect(backend.answered, {1: '/uploads/a.m4a'});
    expect(audio.deleted, hasLength(1));
    expect(find.text('Answer number 1.'), findsOneWidget);

    await tester.tap(find.text('Next question'));
    await tester.pump();
    expect(find.text('Do you read a lot?'), findsOneWidget);
    await tester.tap(find.text('Listen to the question'));
    await tester.pump();
    await tester.tap(find.text('Answer now'));
    await tester.pump();
    expect(audio.stops, greaterThan(0));
    await tester.tap(find.byType(LearnSpeakingMicButton));
    await tester.pump();
    await _finishAnswer(tester);

    backend.submission = _evaluated;
    await tester.tap(find.text('Submit for checking'));
    await _pumpRoute(tester);
    expect(backend.submitted.single, isEmpty);
    await tester.pump(IeltsMockResultCubit.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Fluency & Coherence'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('In Tashkent.'), 200);
    expect(find.text('Where do you live?'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('the recording stops by itself at the limit', (tester) async {
    final audio = _Audio(directory);
    await _open(tester, _Backend(), audio, speakingMockTaskRoute, extra: _ref);
    await _startAnswer(tester, audio);
    for (var second = 0; second < 45; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(audio.isRecording, isFalse);
    await _leave(tester);
  });

  testWidgets('Part 2 gives time to prepare and lets start early', (tester) async {
    final backend = _Backend()..flow['timeAdvice'] = {'prepare': 60, 'stop': 120};
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    await tester.tap(find.text('Listen to the question'));
    await tester.pump();
    audio.finishAsking();
    await tester.pump();
    expect(find.text('1:00'), findsOneWidget);
    await tester.tap(find.text('Start answering'));
    await tester.pump();
    expect(audio.isRecording, isTrue);
    await _leave(tester);
  });

  testWidgets('an answer that was not sent can be sent again', (tester) async {
    final backend = _Backend()..failing['POST $_task/speaking-questions/1/answer'] = 503;
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    await _startAnswer(tester, audio);
    await _finishAnswer(tester);
    expect(find.text('Your answer was not sent'), findsOneWidget);
    expect(audio.deleted, isEmpty);

    backend.failing.clear();
    await tester.tap(find.text('Send again'));
    await _settleUpload(tester);
    expect(find.text('Answer number 1.'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('too many recordings: the answer waits to be sent', (tester) async {
    final backend = _Backend()..failing['POST $_task/speaking-questions/1/answer'] = 429;
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    await _startAnswer(tester, audio);
    await _finishAnswer(tester);
    expect(find.textContaining('Too many recordings in an hour.'), findsOneWidget);
    expect(find.text('Send again'), findsOneWidget);
    expect(audio.deleted, isEmpty);
    await _leave(tester);
  });

  testWidgets('silence asks for a new recording', (tester) async {
    final backend = _Backend()..failing['POST $_task/speaking-questions/1/answer'] = 422;
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    await _startAnswer(tester, audio);
    await _finishAnswer(tester);
    expect(find.textContaining('No speech was recognised.'), findsOneWidget);
    expect(find.text('Tap and answer in English'), findsOneWidget);
    expect(audio.deleted, hasLength(1));
    await _leave(tester);
  });

  testWidgets('without the microphone permission nothing is recorded', (tester) async {
    final audio = _Audio(directory)..isAllowed = false;
    await _open(tester, _Backend(), audio, speakingMockTaskRoute, extra: _ref);
    await _startAnswer(tester, audio);
    expect(find.text('Microphone permission is required.'), findsOneWidget);
    expect(find.text('Tap and answer in English'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('leaving while recording drops the recording', (tester) async {
    final backend = _Backend();
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    await _startAnswer(tester, audio);
    await _leave(tester);
    expect(audio.isRecording, isFalse);
    expect(audio.deleted, hasLength(1));
    expect(backend.answered, isEmpty);
  });

  testWidgets('answered part: the answer can be kept, or all started over', (tester) async {
    final backend = _Backend()..answerAll();
    final audio = _Audio(directory);
    await _open(tester, backend, audio, speakingMockTaskRoute, extra: _ref);
    expect(find.text('Saved 1'), findsOneWidget);

    await tester.tap(find.text('Record again'));
    await tester.pump();
    await tester.tap(find.text('Keep my answer'));
    await tester.pump();
    expect(find.text('Saved 1'), findsOneWidget);

    await tester.tap(find.text('Start over'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start over').last);
    await tester.pumpAndSettle();
    expect(backend.isCleared, isTrue);
    expect(find.text('Listen to the question'), findsOneWidget);
    expect(find.text('Submit for checking'), findsNothing);
    await _leave(tester);
  });

  testWidgets('used-up quota blocks sending', (tester) async {
    final backend = _Backend()
      ..answerAll()
      ..quota = {
        'isQuotaAvailable': false,
        'used': 3,
        'limit': 3,
        'availableAgainAt': '2026-12-16T10:20:00.000Z'
      };
    await _open(tester, backend, _Audio(directory), speakingMockTaskRoute, extra: _ref);
    expect(find.textContaining('All checks are used.'), findsOneWidget);
    await tester.tap(find.text('Submit for checking'), warnIfMissed: false);
    await tester.pump();
    expect(backend.submitted, isEmpty);
    await _leave(tester);
  });
}

const _evaluated = {
  'id': 's1',
  'version': 1,
  'wordCount': 12,
  'status': 'evaluated',
  'bandScore': 5.5,
  'responseText': 'Examiner: Where do you live?\nCandidate: In Tashkent.',
  'criteria': {'fluencyCoherence': 5, 'lexicalResource': 6, 'grammaticalRangeAccuracy': 6},
  'feedback': 'Speak longer.',
  'strengths': <String>[],
  'weaknesses': <String>[],
  'createdAt': '2026-12-16T10:00:00.000Z'
};

Future<void> _startAnswer(WidgetTester tester, _Audio audio) async {
  await tester.tap(find.text('Listen to the question'));
  await tester.pump();
  audio.finishAsking();
  await tester.pump();
  await tester.tap(find.byType(LearnSpeakingMicButton));
  await tester.pump();
}

Future<void> _finishAnswer(WidgetTester tester) async {
  await tester.tap(find.byType(LearnSpeakingMicButton));
  await _settleUpload(tester);
}

/// The upload opens a real file, which the fake time of a test does not wait for.
Future<void> _settleUpload(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 10));
  }
}

Future<void> _pumpRoute(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _open(WidgetTester tester, _Backend backend, _Audio audio, String location,
    {Object? extra}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  sl.registerSingleton<IeltsMockRemoteDataSource>(backend.remote);
  sl.registerFactoryParam<IeltsMockTestsCubit, IeltsMockPart, void>(
      (part, _) => IeltsMockTestsCubit(remote: sl(), part: part));
  sl.registerFactoryParam<SpeakingMockTaskCubit, IeltsMockTaskRef, void>((ref, _) =>
      SpeakingMockTaskCubit(
          remote: sl(), examiner: _Examiner(audio), recorder: _Recorder(audio), ref: ref));
  sl.registerFactoryParam<IeltsMockResultCubit, IeltsMockSubmission, void>(
      (submission, _) => IeltsMockResultCubit(remote: sl(), submission: submission));

  final router = GoRouter(initialLocation: location, initialExtra: extra, routes: [
    GoRoute(
        path: speakingMockRoute,
        builder: (_, __) => const IeltsMockTestsPage(part: IeltsMockPart.speaking)),
    GoRoute(
        path: speakingMockTaskRoute,
        builder: (_, state) => SpeakingMockTaskPage(taskRef: state.extra as IeltsMockTaskRef)),
    GoRoute(
        path: speakingMockResultRoute,
        builder: (_, state) => IeltsMockResultPage(
            part: IeltsMockPart.speaking, submission: state.extra as IeltsMockSubmission)),
  ]);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await _pumpRoute(tester);
}

/// What the fake examiner and microphone did.
class _Audio {
  final Directory directory;

  _Audio(this.directory);

  final List<String> asked = [];
  final List<String> deleted = [];
  int stops = 0;
  bool isAllowed = true;
  bool isRecording = false;
  Completer<void>? asking;

  void finishAsking() => asking?.complete();
}

class _Examiner implements SpeakingMockExaminer {
  final _Audio audio;

  _Examiner(this.audio);

  @override
  Future<void> ask({String? audioUrl, required String text}) {
    audio.asked.add(text);
    return (audio.asking = Completer<void>()).future;
  }

  @override
  Future<void> stop() async {
    audio.stops++;
    if (!(audio.asking?.isCompleted ?? true)) audio.asking!.complete();
  }

  @override
  Future<void> dispose() => stop();
}

class _Recorder implements SpeakingMockRecorder {
  final _Audio audio;

  _Recorder(this.audio);

  @override
  Future<bool> start() async => audio.isRecording = audio.isAllowed;

  @override
  Future<String?> stop() async {
    audio.isRecording = false;
    return '${audio.directory.path}/answer.m4a';
  }

  @override
  Future<void> delete(String path) async => audio.deleted.add(path);

  @override
  Future<void> dispose() async {}
}

/// Answers with the bodies the v2 interceptor leaves for the data sources.
class _Backend {
  static const task = {
    'title': 'Interview',
    'content': {
      'topics': [
        {
          'title': 'Home',
          'items': ['Where do you live?']
        },
        {
          'title': 'Reading',
          'items': ['Do you read a lot?']
        }
      ]
    }
  };

  final Map<String, dynamic> flow = {
    'taskPart': 1,
    'timeAdvice': {'prepare': 0, 'encourage': 15, 'general': 30, 'stop': 45},
    'questions': [
      {'number': 1, 'topicIndex': 0, 'question': 'Where do you live?', 'answer': null},
      {'number': 2, 'topicIndex': 1, 'question': 'Do you read a lot?', 'answer': null}
    ]
  };
  Map<String, dynamic> quota = {'isQuotaAvailable': true, 'used': 0, 'limit': 3};
  Map<String, dynamic> submission = {'id': 's1', 'status': 'pending', 'wordCount': 12};

  final Map<String, int> failing = {};
  final Map<int, String> answered = {};
  final List<Map<String, dynamic>> submitted = [];
  bool isCleared = false;

  void answerAll() {
    for (final question in flow['questions'] as List) {
      (question as Map)['answer'] = 'Saved ${question['number']}';
    }
  }

  late final remote = IeltsMockRemoteDataSource(
      dio: Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          final call = '${options.method} ${options.path}';
          final status = failing[call];
          if (status != null) {
            return handler.reject(DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response(
                    requestOptions: options,
                    statusCode: status,
                    data: {'message': 'Server said no'})));
          }
          handler.resolve(Response(
              requestOptions: options, statusCode: 200, data: _answer(call, options.data)));
        })));

  Object? _answer(String call, Object? body) {
    final answer = RegExp(r'^POST .*/speaking-questions/(\d+)/answer$').firstMatch(call);
    if (answer != null) {
      final number = int.parse(answer.group(1)!);
      answered[number] = (body as Map)['recordingUrl'] as String;
      return {'number': number, 'answer': 'Answer number $number.'};
    }
    switch (call) {
      case 'GET $_base/series':
        return [
          {
            'seriesType': 'academic',
            'code': '21',
            'title': 'Cambridge IELTS 21',
            'tests': [
              {
                'testNumber': 1,
                'parts': [
                  {
                    'testPart': 'speaking',
                    'taskParts': [1, 2, 3]
                  }
                ]
              }
            ]
          }
        ];
      case 'GET $_base/me/scores':
        return {
          'scores': {
            'academic-21-1': {
              'detail': {
                'speaking': {'bandScore': null, 'task1': 5.5}
              }
            }
          }
        };
      case 'GET $_task/speaking-questions':
        return flow;
      case 'GET $_task':
        return task;
      case 'POST /uploads':
        return {'id': 'u1', 'url': '/uploads/a.m4a'};
      case 'DELETE $_task/answer':
        isCleared = true;
        return {'success': true};
      case 'GET $_task/submissions':
        return submitted.isEmpty ? <Object>[] : [submission];
      case 'POST $_task/submissions':
        submitted.add(Map<String, dynamic>.from(body as Map));
        return {'id': 's1', 'status': 'pending', 'wordCount': 12};
      case 'GET $_base/me/submissions/s1':
        return submission;
      case 'GET $_base/me/quota/speaking':
        return quota;
    }
    throw StateError('Unexpected request: $call');
  }
}
