import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart';
import 'package:ustadia_user_app/core/network/api_v2.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';

class DioClient {
  DioClient._();

  static final MemCacheStore _cacheStore = MemCacheStore();
  static bool _hasLoggedFullDebugAccessToken = false;

  static Future<void> clearCache() => _cacheStore.clean();

  @visibleForTesting
  static String sanitizeLogMessageForTest(String message) => _sanitizeLogMessage(message);

  static Dio create(
      {String? baseUrl,
      String Function()? accessTokenGetter,
      Future<void> Function()? onUnauthorized,
      void Function(bool expired)? onSubscriptionExpired,
      bool apiV2 = false}) {
    final options = BaseOptions(
      baseUrl: baseUrl ?? 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      responseType: ResponseType.json,
    );

    final dio = Dio(options);
    // Before the cache, so cached answers are already in the shape the models read.
    if (apiV2) dio.interceptors.add(ApiV2Interceptor());
    final cacheOptions = CacheOptions(
        store: _cacheStore,
        policy: CachePolicy.request,
        // 402 must reach the app: a cached copy would hide an expired subscription.
        hitCacheOnErrorExcept: [401, 402, 403],
        maxStale: const Duration(days: 7));
    dio.interceptors.add(DioCacheInterceptor(options: cacheOptions));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final accessToken = accessTokenGetter?.call() ?? '';
      if (accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
        if (kDebugMode && !_hasLoggedFullDebugAccessToken) {
          _hasLoggedFullDebugAccessToken = true;
          // Intentionally available once for local debug testing only.
          // Never log it from profile/release builds.
          // ignore: avoid_print
          print('[DIO] DEBUG full access token (logged once): $accessToken');
        }
        _log('accessToken: ${_maskSensitiveValue(accessToken)}');
      }
      _logRequestBody(options);
      return handler.next(options);
    }, onResponse: (response, handler) {
      _logResponsePretty(response);
      return handler.next(response);
    }, onError: (error, handler) async {
      if (error.response != null) {
        _logResponsePretty(error.response!);
      }
      final isUnauthorized = error.response?.statusCode == 401;
      final shouldSkipUnauthorizedLogout =
          error.requestOptions.extra['skipUnauthorizedLogout'] == true;
      final accessToken = accessTokenGetter?.call() ?? '';
      if (isUnauthorized &&
          !shouldSkipUnauthorizedLogout &&
          accessToken.isNotEmpty &&
          onUnauthorized != null) {
        await onUnauthorized();
      }
      if (DioErrorMessage.isPaywallResponse(error.response) &&
          accessToken.isNotEmpty) {
        onSubscriptionExpired?.call(DioErrorMessage.isSubscriptionExpiredResponse(error.response));
      }
      return handler.next(error);
    }));
    dio.interceptors.add(
      LogInterceptor(
        requestBody: false,
        responseBody: false,
        logPrint: (obj) => _log(_sanitizeLogMessage(obj.toString())),
      ),
    );
    return dio;
  }

  static void _log(String message) {
    // Keep logging minimal; swap with a proper logger if needed.
    // ignore: avoid_print
    print('[DIO] $message');
  }

  static void _logResponsePretty(Response<dynamic> response) {
    final data = response.data;
    if (data == null) {
      // ignore: avoid_print
      print('[DIO] Response Pretty: status=${response.statusCode}, body: none');
      return;
    }
    String output;
    if (data is String) {
      final decoded = _tryDecodeJson(data);
      if (decoded != null) {
        output = const JsonEncoder.withIndent('  ').convert(_sanitizeForLog(decoded));
      } else {
        output = _singleLine(data);
      }
    } else if (data is Map || data is List) {
      output = const JsonEncoder.withIndent('  ').convert(_sanitizeForLog(data));
    } else {
      output = data.toString();
    }
    // ignore: avoid_print
    print('[DIO] Response Pretty:\\n$output');
  }

  static void _logRequestBody(RequestOptions options) {
    final method = options.method.toUpperCase();
    final body = options.data;
    if (body == null || method == 'GET') {
      _log('request body: none');
      return;
    }
    String output;
    if (body is String) {
      final decoded = _tryDecodeJson(body);
      output = decoded != null
          ? const JsonEncoder.withIndent('  ').convert(_sanitizeForLog(decoded))
          : _singleLine(body);
    } else if (body is Map || body is List) {
      output = const JsonEncoder.withIndent('  ').convert(_sanitizeForLog(body));
    } else {
      output = body.toString();
    }
    _log('request body:\\n$output');
  }

  static dynamic _tryDecodeJson(String value) {
    try {
      return jsonDecode(value);
    } catch (_) {
      return null;
    }
  }

  static dynamic _sanitizeForLog(dynamic value) {
    if (value is Map) {
      return value.map((key, val) {
        final normalizedKey = key.toString().toLowerCase();
        if (_isSensitiveKey(normalizedKey)) {
          return MapEntry(key, _maskSensitiveValue(val?.toString() ?? ''));
        }
        return MapEntry(key, _sanitizeForLog(val));
      });
    }
    if (value is List) {
      return value.map(_sanitizeForLog).toList();
    }
    if (value is String) {
      return _singleLine(value);
    }
    return value?.toString() ?? 'null';
  }

  static String _singleLine(String input) {
    final normalized = input.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 120) return normalized;
    return '${normalized.substring(0, 117)}...';
  }

  static bool _isSensitiveKey(String key) =>
      key.contains('token') ||
      key.contains('authorization') ||
      key.contains('password') ||
      key.contains('secret');

  static String _maskSensitiveValue(String value) {
    if (value.isEmpty) return '';
    if (value.length <= 12) return '***';
    return '${value.substring(0, 6)}...${value.substring(value.length - 4)}';
  }

  static String _sanitizeLogMessage(String message) {
    final withoutBearer = message.replaceAllMapped(RegExp(r'Bearer\s+([A-Za-z0-9_\-.]+)'), (match) {
      return 'Bearer ${_maskSensitiveValue(match.group(1) ?? '')}';
    });
    return withoutBearer.replaceAllMapped(
        RegExp(r'(access[_-]?token|token)(:\s*)([^\s,}]+)', caseSensitive: false),
        (match) =>
            '${match.group(1)}${match.group(2)}${_maskSensitiveValue(match.group(3) ?? '')}');
  }
}
