import 'package:dio/dio.dart';

/// Backend API v2 (`/v2/...`, see ustadia_backend `docs/api-v2.md`).
///
/// Stage 1 of the move to v2: every request goes to `/v2`, and the v2 answer
/// is turned back into the shape the v1 models read, so no model has to change
/// yet:
///
/// - `{ data, meta, message }` is unwrapped: an object's fields come back to the
///   top level (also kept under `data`), a list stays a list, a paginated list
///   becomes `{ items, data, page, limit, total, totalPages }`, an empty answer
///   (`204`, `data: null`) becomes `{ success: true, message? }`.
/// - v2 keys are camelCase; each key also gets its snake_case twin
///   (`createdAt` → `created_at`) so `json['created_at']` keeps working.
/// - v2 errors `{ statusCode, code, message, details }`: an object in `details`
///   comes back to the top level (e.g. `isDeleted`).
///
/// Stage 2 moves each model to the camelCase v2 fields; when nothing reads the
/// snake_case twins any more, [apiV2Compat] goes away.
///
/// Runs before the cache interceptor, so cached answers are already converted.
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
      response.data = apiV2Compat(response.data);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    if (response != null && isApiV2Path(err.requestOptions.path)) {
      response.data = apiV2ErrorCompat(response.data);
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

/// Turns a v2 success body into the v1 shape (see [ApiV2Interceptor]).
dynamic apiV2Compat(dynamic body) {
  if (body == null || (body is String && body.isEmpty)) return <String, dynamic>{'success': true};
  if (body is! Map || !body.containsKey('data')) return withSnakeCaseKeys(body);

  final data = body['data'];
  final meta = body['meta'];
  final message = body['message'];
  final extra = <String, dynamic>{if (message is String) 'message': message};

  if (meta is Map) {
    return <String, dynamic>{
      ...withSnakeCaseKeys(meta) as Map<String, dynamic>,
      'items': withSnakeCaseKeys(data),
      'data': withSnakeCaseKeys(data),
      ...extra,
    };
  }
  if (data is List) return withSnakeCaseKeys(data);
  if (data is Map) {
    final result = withSnakeCaseKeys(data) as Map<String, dynamic>;
    // v1 answered either `{ ...fields }` or `{ data: {...fields} }`.
    if (!result.containsKey('data')) result['data'] = withSnakeCaseKeys(data);
    return <String, dynamic>{...result, ...extra};
  }
  if (data == null) return <String, dynamic>{'success': true, ...extra};
  return data;
}

/// Turns a v2 error body into the v1 shape (see [ApiV2Interceptor]).
dynamic apiV2ErrorCompat(dynamic body) {
  if (body is! Map) return body;
  final details = body['details'];
  return <String, dynamic>{
    if (details is Map) ...withSnakeCaseKeys(details) as Map<String, dynamic>,
    ...withSnakeCaseKeys(body) as Map<String, dynamic>,
  };
}

final _camelBoundary = RegExp(r'([a-z0-9])([A-Z])');

/// `totalPages` → `total_pages`.
String toSnakeCase(String key) =>
    key.replaceAllMapped(_camelBoundary, (m) => '${m[1]}_${m[2]}').toLowerCase();

/// Copies maps and lists; every camelCase key also gets its snake_case twin.
/// A key that already exists is never overwritten.
dynamic withSnakeCaseKeys(dynamic value) {
  if (value is List) return value.map(withSnakeCaseKeys).toList();
  if (value is Map) {
    final result = <String, dynamic>{};
    value.forEach((key, val) => result[key.toString()] = withSnakeCaseKeys(val));
    value.forEach((key, val) {
      final snake = toSnakeCase(key.toString());
      if (!result.containsKey(snake)) result[snake] = withSnakeCaseKeys(val);
    });
    return result;
  }
  return value;
}
