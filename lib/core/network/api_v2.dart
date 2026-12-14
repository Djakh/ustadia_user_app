import 'package:dio/dio.dart';

/// Backend API v2 (`/v2/...`, see ustadia_backend `docs/api-v2.md`).
///
/// Every request goes to `/v2`. Keys are camelCase on both sides, and the
/// models read them as they come. The v2 envelope is opened here, in one place,
/// so each data source reads the payload itself:
///
/// - `{ data, meta, message }`: an object's fields come to the top level (also
///   kept under `data`), a list stays a list, a paginated list becomes
///   `{ items, data, page, limit, total, totalPages }`, an empty answer
///   (`204`, `data: null`) becomes `{ success: true, message? }`.
/// - errors `{ statusCode, code, message, details }`: an object in `details`
///   comes to the top level (e.g. `isDeleted`).
///
/// Runs before the cache interceptor, so cached answers are already opened.
class ApiV2Interceptor extends Interceptor {
  static const prefix = '/v2';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.path = apiV2Path(options.path);
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (isApiV2Path(response.requestOptions.path)) {
      response.data = unwrapApiV2Body(response.data);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    if (response != null && isApiV2Path(err.requestOptions.path)) {
      response.data = unwrapApiV2Error(response.data);
    }
    handler.next(err);
  }
}

/// `/auth/login` → `/v2/auth/login`. Absolute URLs and `/v2/...` stay as they are.
String apiV2Path(String path) {
  if (!path.startsWith('/') || isApiV2Path(path)) return path;
  return '${ApiV2Interceptor.prefix}$path';
}

bool isApiV2Path(String path) =>
    path == ApiV2Interceptor.prefix || path.startsWith('${ApiV2Interceptor.prefix}/');

/// Opens a v2 success body (see [ApiV2Interceptor]).
dynamic unwrapApiV2Body(dynamic body) {
  if (body == null || (body is String && body.isEmpty)) return <String, dynamic>{'success': true};
  if (body is! Map || !body.containsKey('data')) return body;

  final data = body['data'];
  final meta = body['meta'];
  final message = body['message'];
  final extra = <String, dynamic>{if (message is String) 'message': message};

  if (meta is Map) {
    return <String, dynamic>{
      ...Map<String, dynamic>.from(meta),
      'items': data,
      'data': data,
      ...extra,
    };
  }
  if (data is List) return data;
  if (data is Map) {
    final result = Map<String, dynamic>.from(data);
    // Data sources read either `{ ...fields }` or `{ data: {...fields} }`.
    if (!result.containsKey('data')) result['data'] = Map<String, dynamic>.from(data);
    return <String, dynamic>{...result, ...extra};
  }
  if (data == null) return <String, dynamic>{'success': true, ...extra};
  return data;
}

/// Opens a v2 error body (see [ApiV2Interceptor]).
dynamic unwrapApiV2Error(dynamic body) {
  if (body is! Map) return body;
  final details = body['details'];
  return <String, dynamic>{
    if (details is Map) ...Map<String, dynamic>.from(details),
    ...Map<String, dynamic>.from(body),
  };
}

final _snakeKey = RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)+$');
final _snakeBoundary = RegExp(r'_([a-z0-9])');

/// Snake_case enum values that are object keys (e.g. a stats map keyed by XP
/// source). They are data, so they stay as they are, like in the backend's
/// `SNAKE_ENUM_VALUE_KEYS`.
const _snakeEnumValueKeys = {
  'analyze_student_work', 'assignment_answer_correct', 'assignment_completion',
  'bonus_achievement', 'clear_history', 'create_assessment', 'edtech_news_innovations',
  'flashcard_completion', 'generate_content', 'get_history', 'history_cleared',
  'ielts_practice', 'in_progress', 'join_teacher_room', 'leave_teacher_room',
  'lesson_completion', 'manual_adjustment', 'not_completed', 'not_revealed',
  'practice_answer_correct', 'practice_completion', 'provide_feedback',
  'section_completion', 'speaking_part1', 'speaking_part2', 'speaking_part3',
  'student_success', 'technology_in_education', 'ustadia_features_updates',
  'vocabulary_learning', 'word_rain', 'writing_task1', 'writing_task2',
};

/// `created_at` → `createdAt`, with the backend's rules.
String toCamelCaseKey(String key) {
  if (!_snakeKey.hasMatch(key) || _snakeEnumValueKeys.contains(key)) return key;
  return key.replaceAllMapped(_snakeBoundary, (m) => m[1]!.toUpperCase());
}

/// Copies maps and lists with camelCase keys, for JSON that does not come
/// through the v2 HTTP API (socket.io events). A key that already exists wins.
dynamic withCamelCaseKeys(dynamic value) {
  if (value is List) return value.map(withCamelCaseKeys).toList();
  if (value is Map) {
    final result = <String, dynamic>{};
    value.forEach((key, val) {
      final name = key.toString();
      if (toCamelCaseKey(name) == name) result[name] = withCamelCaseKeys(val);
    });
    value.forEach((key, val) {
      final camel = toCamelCaseKey(key.toString());
      result.putIfAbsent(camel, () => withCamelCaseKeys(val));
    });
    return result;
  }
  return value;
}
