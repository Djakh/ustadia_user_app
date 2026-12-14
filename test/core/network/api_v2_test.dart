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

  group('apiV2Compat', () {
    test('brings object fields back to the top level with snake_case twins', () {
      final result = apiV2Compat({
        'data': {'accessToken': 't', 'user': {'firstName': 'Ali'}},
        'message': 'ok',
      }) as Map<String, dynamic>;
      expect(result['accessToken'], 't');
      expect(result['access_token'], 't');
      expect(result['user']['first_name'], 'Ali');
      expect(result['message'], 'ok');
      expect(result['data']['access_token'], 't');
    });

    test('keeps a field named data', () {
      final result = apiV2Compat({
        'data': {'slot': 1, 'data': {'level': 3}},
      }) as Map<String, dynamic>;
      expect(result['data'], {'level': 3});
    });

    test('never overwrites an existing snake_case key', () {
      final result = withSnakeCaseKeys({'totalXp': 1, 'total_xp': 2}) as Map<String, dynamic>;
      expect(result['total_xp'], 2);
    });

    test('turns paginated lists into items + meta', () {
      final result = apiV2Compat({
        'data': [
          {'createdAt': 'x'}
        ],
        'meta': {'page': 1, 'limit': 10, 'total': 1, 'totalPages': 1},
      }) as Map<String, dynamic>;
      expect(result['items'][0]['created_at'], 'x');
      expect(result['data'], result['items']);
      expect(result['totalPages'], 1);
      expect(result['total_pages'], 1);
    });

    test('unwraps plain lists', () {
      expect(apiV2Compat({'data': [1, 2]}), [1, 2]);
    });

    test('turns empty answers into success', () {
      expect(apiV2Compat(null), {'success': true});
      expect(apiV2Compat(''), {'success': true});
      expect(apiV2Compat({'data': null, 'message': 'Deleted'}), {'success': true, 'message': 'Deleted'});
    });

    test('unwraps scalars', () {
      expect(apiV2Compat({'data': 5}), 5);
    });
  });

  group('apiV2ErrorCompat', () {
    test('keeps code and message and brings details to the top level', () {
      final result = apiV2ErrorCompat({
        'statusCode': 403,
        'code': 'ACCOUNT_DELETED',
        'message': 'Account deleted',
        'details': {'isDeleted': true},
      }) as Map<String, dynamic>;
      expect(result['code'], 'ACCOUNT_DELETED');
      expect(result['message'], 'Account deleted');
      expect(result['isDeleted'], true);
      expect(result['status_code'], 403);
    });
  });

  group('ApiV2Interceptor', () {
    test('sends requests to /v2 and converts the answer', () async {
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
      expect(response.data['first_name'], 'Ali');
    });
  });
}
