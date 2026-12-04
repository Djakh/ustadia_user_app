import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/features/learn/data/datasources/learn_remote_data_source.dart';
import 'package:ustadia_user_app/features/learn/presentation/bloc/learn_units_bloc/learn_units_bloc.dart';
import 'package:ustadia_user_app/features/learn/presentation/bloc/learn_units_bloc/learn_units_event.dart';

/// Answers each request with [respond], recording the query of every call.
Dio fakeDio(FutureOr<Map<String, dynamic>> Function(RequestOptions options) respond,
    List<Map<String, dynamic>> calls) {
  final dio = Dio(BaseOptions(baseUrl: 'https://dev.backend.ustadia.com'));
  dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
    calls.add(Map.of(options.queryParameters));
    handler.resolve(Response<Map<String, dynamic>>(
        requestOptions: options, data: await respond(options)));
  }));
  return dio;
}

void main() {
  test('lessons are read from every page and kept in order', () async {
    final calls = <Map<String, dynamic>>[];
    final dio = fakeDio((options) {
      final page = options.queryParameters['page'] as int;
      return {
        'data': [
          {'id': 'lesson_${page}a', 'order_index': 10 - page * 2},
          {'id': 'lesson_${page}b', 'order_index': 11 - page * 2},
        ],
        'page': page,
        'limit': 2,
        'total': 5,
        'totalPages': 3,
      };
    }, calls);

    final lessons = await LearnRemoteDataSource(dio: dio).fetchLessons(limit: 2);

    expect(calls.map((query) => query['page']), [1, 2, 3]);
    expect(lessons.length, 6);
    expect(lessons.map((lesson) => lesson.orderIndex), [4, 5, 6, 7, 8, 9]);
  });

  test('without pagination meta only the first page is read', () async {
    final calls = <Map<String, dynamic>>[];
    final dio = fakeDio(
        (_) => {
              'data': [
                {'id': 'unit_1', 'order_index': 1}
              ]
            },
        calls);

    final units = await LearnRemoteDataSource(dio: dio).fetchUnits(lessonId: 'lesson_1');

    expect(calls, [
      {'lessonId': 'lesson_1', 'page': 1, 'limit': LearnRemoteDataSource.pageLimit}
    ]);
    expect(units.single.id, 'unit_1');
  });

  test('a slow answer for a lesson the student left does not replace the current units',
      () async {
    final slowAnswer = Completer<Map<String, dynamic>>();
    final dio = fakeDio((options) {
      final lessonId = options.queryParameters['lessonId'];
      if (lessonId == 'old') return slowAnswer.future;
      return {
        'data': [
          {'id': 'new_unit', 'order_index': 1}
        ]
      };
    }, []);
    final bloc = LearnUnitsBloc(learnRemoteDataSource: LearnRemoteDataSource(dio: dio));
    addTearDown(bloc.close);

    bloc.add(const LearnUnitsRequested(lessonId: 'old'));
    await pumpEventQueue();
    bloc.add(const LearnUnitsRequested(lessonId: 'new'));
    await pumpEventQueue();
    expect(bloc.state.units.single.id, 'new_unit');

    slowAnswer.complete({
      'data': [
        {'id': 'old_unit', 'order_index': 1}
      ]
    });
    await pumpEventQueue();

    expect(bloc.state.lessonId, 'new');
    expect(bloc.state.status, Status.success);
    expect(bloc.state.units.single.id, 'new_unit');
  });
}
