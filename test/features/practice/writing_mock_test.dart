import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_result_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/writing_mock/writing_mock_task_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_tests_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/ielts_mock/ielts_mock_result_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/writing_mock/writing_mock_task_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/ielts_mock/ielts_mock_tests_page.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

const _base = '/students/system-practice/ielts';
const _task = '$_base/tests/academic/21/1/parts/writing/tasks/2';
const _ref = IeltsMockTaskRef(
    part: IeltsMockPart.writing,
    seriesType: 'academic',
    seriesCode: '21',
    testNumber: 1,
    taskPart: 2);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => EasyLocalization.logger.enableLevels = []);
  tearDown(() => sl.reset());

  test('counts words like the backend', () {
    expect(countWritingWords(''), 0);
    expect(countWritingWords('  The chart - shows\n62% of  it. '), 6);
    expect(countWritingWords('— … !'), 0);
    expect(countWritingWords("Don't re-use"), 2);
  });

  group('data source', () {
    test('keeps only tests with a writing part', () async {
      final backend = _Backend()
        ..series = [
          _series([
            {
              'testNumber': 1,
              'parts': [
                {
                  'testPart': 'writing',
                  'taskParts': [1, 2]
                }
              ]
            },
            {
              'testNumber': 2,
              'parts': [
                {
                  'testPart': 'reading',
                  'taskParts': [1]
                }
              ]
            }
          ]),
          _series([])
        ];
      final series = await backend.remote.fetchSeries(IeltsMockPart.writing);
      expect(series, hasLength(1));
      expect(series.single.tests.single.number, 1);
      expect(series.single.tests.single.taskParts, [1, 2]);
    });

    test('reads the chart table and the bands', () async {
      final task = WritingMockTask.fromJson(const {
        'taskPart': 1,
        'content': {
          'prompt': ['The table shows...'],
          'imageUrl': '/uploads/chart.png',
          'table': {
            'columns': ['', 2010],
            'rows': [
              ['UK', 62]
            ]
          }
        }
      });
      expect(task.minWords, 150);
      expect(task.duration, const Duration(minutes: 20));
      expect(task.table!.rows.single, ['UK', '62']);

      final scores = IeltsMockScores.fromJson(const {
        'scores': {
          'academic-21-1': {
            'detail': {
              'writing': {'bandScore': null, 'task1': null, 'task2': 6.5}
            }
          }
        }
      }, IeltsMockPart.writing);
      expect(scores.taskBand(_ref), 6.5);
      expect(scores.moduleBand(_ref), isNull);
    });
  });

  testWidgets('list shows tests and the band, a task opens from it', (tester) async {
    final backend = _Backend();
    await _open(tester, backend, writingMockRoute);

    expect(find.text('Cambridge IELTS 21'), findsOneWidget);
    expect(find.text('6.5'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await tester.pumpAndSettle();
    expect(find.text('Some people think cities are better.'), findsOneWidget);
    expect(find.text('40:00'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('list failure offers a reload', (tester) async {
    final backend = _Backend()..failing.add('GET $_base/series');
    await _open(tester, backend, writingMockRoute);
    expect(find.text('Reload'), findsOneWidget);

    backend.failing.clear();
    await tester.tap(find.text('Reload'));
    await tester.pumpAndSettle();
    expect(find.text('Cambridge IELTS 21'), findsOneWidget);
  });

  testWidgets('draft comes back with the time that was left and is saved while typing',
      (tester) async {
    final backend = _Backend()..draft = {'responseText': 'Cities grow', 'timeSpentSeconds': 600};
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);

    expect(_editorText(tester), 'Cities grow');
    expect(find.text('30:00'), findsOneWidget);
    expect(_submitEnabled(tester), isFalse);

    await tester.enterText(find.byType(TextField), 'Cities grow f');
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Cities grow fast');
    await tester.pump(const Duration(seconds: 1));
    expect(backend.savedDrafts, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(backend.savedDrafts.single['responseText'], 'Cities grow fast');
    expect(backend.savedDrafts.single['timeSpentSeconds'], greaterThanOrEqualTo(602));
    expect(find.text('Draft saved'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('leaving the page saves what was just typed', (tester) async {
    final backend = _Backend();
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);
    await tester.enterText(find.byType(TextField), 'Last words');
    await _leave(tester);
    expect(backend.savedDrafts.single['responseText'], 'Last words');
  });

  testWidgets('submits, waits for the check and shows the feedback', (tester) async {
    final backend = _Backend();
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);

    await tester.enterText(find.byType(TextField), _words(260));
    await tester.pump();
    expect(_submitEnabled(tester), isTrue);
    await tester.tap(find.text('Submit for checking'));
    await _pumpRoute(tester);

    expect(backend.submitted.single, _words(260));
    expect(find.text('Checking your writing...'), findsOneWidget);

    await tester.pump(IeltsMockResultCubit.pollInterval);
    await tester.pump();
    expect(find.text('Checking your writing...'), findsOneWidget);

    backend.submission = _evaluated;
    await tester.pump(IeltsMockResultCubit.pollInterval);
    await tester.pumpAndSettle();
    expect(find.text('6.5'), findsWidgets);
    expect(find.text('Task Response'), findsOneWidget);
    expect(find.text('Good answer.'), findsOneWidget);

    await tester.tap(find.text('Back to the task'));
    await tester.pumpAndSettle();
    expect(find.text('My results'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse, reason: 'the keyboard must stay closed');
    // The draft saved after sending starts the next attempt with a full clock.
    expect(backend.savedDrafts.last['timeSpentSeconds'], lessThan(5));
    await _leave(tester);
  });

  testWidgets('warns about a short answer before spending a check', (tester) async {
    final backend = _Backend();
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);
    await tester.enterText(find.byType(TextField), _words(40));
    await tester.pump();
    await tester.tap(find.text('Submit for checking'));
    await tester.pumpAndSettle();
    expect(find.text('Your answer is short'), findsOneWidget);

    await tester.tap(find.text('Keep writing'));
    await tester.pumpAndSettle();
    expect(backend.submitted, isEmpty);
    expect(_editorText(tester), _words(40));
    await _leave(tester);
  });

  testWidgets('an answer over 1000 words cannot be sent', (tester) async {
    await _open(tester, _Backend(), writingMockTaskRoute, extra: _ref);
    await tester.enterText(find.byType(TextField), _words(1001));
    await tester.pump();
    expect(find.text('1001 / 1000 words'), findsOneWidget);
    expect(find.text('Your answer is too long. Shorten it to 1000 words.'), findsOneWidget);
    expect(_submitEnabled(tester), isFalse);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), _words(1000));
    await tester.pump();
    expect(_submitEnabled(tester), isTrue);
    await _leave(tester);
  });

  testWidgets('used-up quota blocks sending', (tester) async {
    final backend = _Backend()
      ..quota = {
        'isQuotaAvailable': false,
        'used': 2,
        'limit': 2,
        'availableAgainAt': '2026-12-16T10:20:00.000Z'
      };
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);
    await tester.enterText(find.byType(TextField), _words(260));
    await tester.pump();
    expect(_submitEnabled(tester), isFalse);
    expect(find.textContaining('All checks are used.'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('a rejected answer stays in the editor', (tester) async {
    final backend = _Backend()..failing.add('POST $_task/submissions');
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);
    await tester.enterText(find.byType(TextField), _words(260));
    await tester.pump();
    await tester.tap(find.text('Submit for checking'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Server said no'), findsOneWidget);
    expect(_editorText(tester), _words(260));
    expect(backend.savedDrafts.last['responseText'], _words(260));
    await _leave(tester);
  });

  testWidgets('failed check can be asked for again', (tester) async {
    final backend = _Backend();
    await _open(tester, backend, writingMockResultRoute,
        extra: const IeltsMockSubmission(id: 's1', status: IeltsMockSubmissionStatus.failed));
    expect(find.text('Your writing could not be checked'), findsOneWidget);

    backend.submission = _evaluated;
    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();
    expect(find.text('Good answer.'), findsOneWidget);
  });

  testWidgets('gives up waiting after a while instead of spinning forever', (tester) async {
    await _open(tester, _Backend(), writingMockResultRoute,
        extra: const IeltsMockSubmission(id: 's1'));
    for (var i = 0; i <= IeltsMockResultCubit.maxPolls; i++) {
      await tester.pump(IeltsMockResultCubit.pollInterval);
    }
    await tester.pump();
    expect(find.text('This is taking longer than usual'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);
  });

  testWidgets('Task 1 table fits a narrow phone', (tester) async {
    final backend = _Backend()
      ..taskContent = {
        'prompt': [
          'You should spend about 20 minutes on this task.',
          'The table shows energy use.'
        ],
        'minWords': 150,
        'table': {
          'title': 'Energy',
          'columns': ['Country', for (var year = 2010; year < 2022; year++) '$year'],
          'rows': [
            ['Great Britain', for (var i = 0; i < 12; i++) '$i%'],
            ['Japan', '5%']
          ]
        }
      };
    await _open(tester, backend, writingMockTaskRoute, extra: _ref);
    expect(find.text('Great Britain'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _leave(tester);
  });
}

const _evaluated = {
  'id': 's1',
  'version': 1,
  'wordCount': 260,
  'status': 'evaluated',
  'bandScore': 6.5,
  'criteria': {
    'taskResponse': 6,
    'coherenceCohesion': 7,
    'lexicalResource': 6.5,
    'grammaticalRangeAccuracy': 6
  },
  'feedback': 'Good answer.',
  'strengths': ['Clear position'],
  'weaknesses': ['Repeats words'],
  'createdAt': '2026-12-16T10:00:00.000Z'
};

String _words(int count) => List.filled(count, 'word').join(' ');

Map<String, dynamic> _series(List<Map<String, dynamic>> tests) =>
    {'seriesType': 'academic', 'code': '21', 'title': 'Cambridge IELTS 21', 'tests': tests};

String _editorText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

bool _submitEnabled(WidgetTester tester) {
  final button = find.ancestor(
      of: find.text('Submit for checking'),
      matching: find.byWidgetPredicate((widget) => widget is InkWell || widget is GestureDetector));
  final widget = tester.widget(button.first);
  return widget is InkWell ? widget.onTap != null : (widget as GestureDetector).onTap != null;
}

/// The waiting page animates forever, so `pumpAndSettle` would never return.
Future<void> _pumpRoute(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Closes the pages, so their timers stop before the test ends.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _open(WidgetTester tester, _Backend backend, String location, {Object? extra}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  sl.registerSingleton<IeltsMockRemoteDataSource>(backend.remote);
  sl.registerFactoryParam<IeltsMockTestsCubit, IeltsMockPart, void>(
      (part, _) => IeltsMockTestsCubit(remote: sl(), part: part));
  sl.registerFactoryParam<WritingMockTaskCubit, IeltsMockTaskRef, void>(
      (ref, _) => WritingMockTaskCubit(remote: sl(), ref: ref));
  sl.registerFactoryParam<IeltsMockResultCubit, IeltsMockSubmission, void>(
      (submission, _) => IeltsMockResultCubit(remote: sl(), submission: submission));

  final router = GoRouter(initialLocation: location, initialExtra: extra, routes: [
    GoRoute(
        path: writingMockRoute,
        builder: (_, __) => const IeltsMockTestsPage(part: IeltsMockPart.writing)),
    GoRoute(
        path: writingMockTaskRoute,
        builder: (_, state) => WritingMockTaskPage(taskRef: state.extra as IeltsMockTaskRef)),
    GoRoute(
        path: writingMockResultRoute,
        builder: (_, state) => IeltsMockResultPage(
            part: IeltsMockPart.writing, submission: state.extra as IeltsMockSubmission)),
  ]);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await _pumpRoute(tester);
}

/// Answers with the bodies the v2 interceptor leaves for the data sources.
class _Backend {
  List<Map<String, dynamic>> series = [
    _series([
      {
        'testNumber': 1,
        'parts': [
          {
            'testPart': 'writing',
            'taskParts': [1, 2]
          }
        ]
      }
    ])
  ];
  Map<String, dynamic> taskContent = {
    'prompt': ['Write about the following topic:', 'Some people think cities are better.'],
    'minWords': 250
  };
  Map<String, dynamic> draft = {'responseText': '', 'timeSpentSeconds': 0};
  Map<String, dynamic> quota = {'isQuotaAvailable': true, 'used': 0, 'limit': 2};
  Map<String, dynamic> submission = {'id': 's1', 'status': 'pending', 'wordCount': 260};

  final Set<String> failing = {};
  final List<Map<String, dynamic>> savedDrafts = [];
  final List<String> submitted = [];

  late final remote = IeltsMockRemoteDataSource(
      dio: Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          final call = '${options.method} ${options.path}';
          if (failing.contains(call)) {
            return handler.reject(DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response(
                    requestOptions: options,
                    statusCode: 400,
                    data: {'message': 'Server said no'})));
          }
          handler.resolve(Response(
              requestOptions: options, statusCode: 200, data: _answer(call, options.data)));
        })));

  Object? _answer(String call, Object? body) {
    switch (call) {
      case 'GET $_base/series':
        return series;
      case 'GET $_base/me/scores':
        return {
          'scores': {
            'academic-21-1': {
              'detail': {
                'writing': {'bandScore': null, 'task1': null, 'task2': 6.5}
              }
            }
          }
        };
      case 'GET $_task':
        return {'taskPart': 2, 'content': taskContent};
      case 'GET $_task/answer':
        return draft;
      case 'PUT $_task/answer':
        savedDrafts.add(Map<String, dynamic>.from(body as Map));
        return body;
      case 'GET $_task/submissions':
        return submitted.isEmpty ? <Object>[] : [submission];
      case 'POST $_task/submissions':
        submitted.add((body as Map)['responseText'] as String);
        return submission;
      case 'GET $_base/me/submissions/s1':
      case 'POST $_base/me/submissions/s1/retry':
        return submission;
      case 'GET $_base/me/quota/writing':
        return quota;
    }
    throw StateError('Unexpected request: $call');
  }
}
