import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/core/network/api_v2.dart';

void main() {
  group('apiV2Path', () {
    test('prefixes relative paths once', () {
      expect(apiV2Path('/auth/login'), '/v2/auth/login');
      expect(apiV2Path('/v2/auth/login'), '/v2/auth/login');
      expect(apiV2Path('https://example.com/x'), 'https://example.com/x');
    });

    test('does not treat /v2something as v2', () {
      expect(apiV2Path('/v2things'), '/v2/v2things');
    });
  });

  group('unwrapApiV2Body', () {
    test('brings object fields to the top level and keeps keys as they are', () {
      final result = unwrapApiV2Body({
        'data': {'accessToken': 't', 'user': {'firstName': 'Ali'}},
        'message': 'ok',
      }) as Map<String, dynamic>;
      expect(result['accessToken'], 't');
      expect(result.containsKey('access_token'), isFalse);
      expect(result['user'], {'firstName': 'Ali'});
      expect(result['message'], 'ok');
      expect(result['data']['accessToken'], 't');
    });

    test('keeps a field named data', () {
      final result = unwrapApiV2Body({
        'data': {'slot': 1, 'data': {'level': 3}},
      }) as Map<String, dynamic>;
      expect(result['data'], {'level': 3});
    });

    test('turns paginated lists into items + meta', () {
      final result = unwrapApiV2Body({
        'data': [
          {'createdAt': 'x'}
        ],
        'meta': {'page': 1, 'limit': 10, 'total': 1, 'totalPages': 1},
      }) as Map<String, dynamic>;
      expect(result['items'][0]['createdAt'], 'x');
      expect(result['data'], result['items']);
      expect(result['totalPages'], 1);
    });

    test('unwraps plain lists', () {
      expect(unwrapApiV2Body({'data': [1, 2]}), [1, 2]);
    });

    test('turns empty answers into success', () {
      expect(unwrapApiV2Body(null), {'success': true});
      expect(unwrapApiV2Body(''), {'success': true});
      expect(unwrapApiV2Body({'data': null, 'message': 'Deleted'}), {'success': true, 'message': 'Deleted'});
    });

    test('unwraps scalars', () {
      expect(unwrapApiV2Body({'data': 5}), 5);
    });
  });

  group('unwrapApiV2Error', () {
    test('keeps code and message and brings details to the top level', () {
      final result = unwrapApiV2Error({
        'statusCode': 403,
        'code': 'ACCOUNT_DELETED',
        'message': 'Account deleted',
        'details': {'isDeleted': true},
      }) as Map<String, dynamic>;
      expect(result['code'], 'ACCOUNT_DELETED');
      expect(result['message'], 'Account deleted');
      expect(result['isDeleted'], true);
      expect(result['statusCode'], 403);
    });
  });

  group('withCamelCaseKeys', () {
    test('camelizes nested keys like the backend', () {
      expect(
        withCamelCaseKeys({
          'created_at': 'x',
          'items': [
            {'topic_id': 't', 'part_1': 1}
          ],
        }),
        {
          'createdAt': 'x',
          'items': [
            {'topicId': 't', 'part1': 1}
          ],
        },
      );
    });

    test('keeps snake_case enum keys and lets an existing camelCase key win', () {
      expect(withCamelCaseKeys({'word_rain': 3, 'in_progress': 1}), {'word_rain': 3, 'in_progress': 1});
      expect(withCamelCaseKeys({'createdAt': 'camel', 'created_at': 'snake'}), {'createdAt': 'camel'});
    });
  });

  group('ApiV2Interceptor', () {
    test('sends requests to /v2 and opens the answer', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
      dio.interceptors.add(ApiV2Interceptor());
      String? sentPath;
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        sentPath = options.path;
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: {
            'data': {'firstName': 'Ali'}
          }),
          true,
        );
      }));
      final response = await dio.get('/users/profile');
      expect(sentPath, '/v2/users/profile');
      expect(response.data['firstName'], 'Ali');
    });
  });
}
