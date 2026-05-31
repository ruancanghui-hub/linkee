// ignore_for_file: argument_type_not_assignable, undefined_method, unused_import, invalid_null_aware_operator
import 'dart:convert';
import 'dart:developer';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:till365/core/config/env_config.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

typedef HttpTokenProvider = String? Function();

/// 网络层（自参考工程迁移，单例 Dio + 拦截器）。
class HttpUtils {
  HttpUtils._internal() {
    final options = BaseOptions(
      baseUrl: EnvConfig.baseUrl,
      connectTimeout: const Duration(milliseconds: 30000),
      headers: {},
      contentType: 'application/json; charset=utf-8',
      responseType: ResponseType.json,
    );

    dio = Dio(options);

    if (!kIsWeb) {
      final cookieJar = CookieJar();
      dio.interceptors.add(CookieManager(cookieJar) as Interceptor);
    }

    if (!EnvConfig.isProd) {
      dio.interceptors.add(_CustomLogInterceptor());
    }

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.next(options),
        onResponse: (response, handler) => handler.next(response),
        onError: (DioException e, handler) {
          final eInfo = createErrorEntity(e);
          switch (eInfo.code) {
            case 401:
              break;
            default:
              break;
          }
          return handler.next(e);
        },
      ),
    );
  }

  static final HttpUtils _instance = HttpUtils._internal();
  factory HttpUtils() => _instance;

  static HttpTokenProvider? tokenProvider;

  late Dio dio;
  CancelToken cancelToken = CancelToken();

  Map<String, dynamic> getAuthorizationHeader() {
    final token = tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      return {'Authorization': 'JWT $token'};
    }
    return {};
  }

  Future<dynamic> get(String path, {dynamic params, Options? options}) async {
    var requestOptions = options ?? Options();
    final authorization = getAuthorizationHeader();
    if (authorization.isNotEmpty) {
      requestOptions = requestOptions.copyWith(headers: authorization);
    }
    final response = await dio.get(
      path,
      queryParameters: params is Map<String, dynamic> ? params : null,
      options: requestOptions,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  Future<dynamic> post(String path, {dynamic params, Options? options}) async {
    var requestOptions = options ?? Options();
    final authorization = getAuthorizationHeader();
    if (authorization.isNotEmpty) {
      requestOptions = requestOptions.copyWith(headers: authorization);
    }
    final response = await dio.post(
      path,
      data: params,
      options: requestOptions,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  Future<dynamic> put(String path, {dynamic params, Options? options}) async {
    var requestOptions = options ?? Options();
    final authorization = getAuthorizationHeader();
    if (authorization.isNotEmpty) {
      requestOptions = requestOptions.copyWith(headers: authorization);
    }
    final response = await dio.put(
      path,
      data: params,
      options: requestOptions,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  Future<dynamic> patch(String path, {dynamic params, Options? options}) async {
    var requestOptions = options ?? Options();
    final authorization = getAuthorizationHeader();
    if (authorization.isNotEmpty) {
      requestOptions = requestOptions.copyWith(headers: authorization);
    }
    final response = await dio.patch(
      path,
      data: params,
      options: requestOptions,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  Future<dynamic> delete(
    String path, {
    dynamic params,
    Options? options,
  }) async {
    var requestOptions = options ?? Options();
    final authorization = getAuthorizationHeader();
    if (authorization.isNotEmpty) {
      requestOptions = requestOptions.copyWith(headers: authorization);
    }
    final response = await dio.delete(
      path,
      data: params,
      options: requestOptions,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  Future<dynamic> postForm(
    String path, {
    dynamic params,
    Options? options,
  }) async {
    var requestOptions = options ?? Options();
    final authorization = getAuthorizationHeader();
    if (authorization.isNotEmpty) {
      requestOptions = requestOptions.copyWith(headers: authorization);
    }
    final map = params is Map<String, dynamic> ? params : <String, dynamic>{};
    final response = await dio.post(
      path,
      data: FormData.fromMap(map),
      options: requestOptions,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  ErrorEntity createErrorEntity(DioException error) {
    final l10n = lookupAppLocalizations(AppLocaleHolder.value);
    switch (error.type) {
      case DioExceptionType.cancel:
        return ErrorEntity(code: -1, message: l10n.networkErrCancelled);
      case DioExceptionType.connectionTimeout:
        return ErrorEntity(code: -1, message: l10n.networkErrConnectionTimeout);
      case DioExceptionType.sendTimeout:
        return ErrorEntity(code: -1, message: l10n.networkErrSendTimeout);
      case DioExceptionType.receiveTimeout:
        return ErrorEntity(code: -1, message: l10n.networkErrReceiveTimeout);
      case DioExceptionType.badResponse:
        try {
          final errCode = error.response?.statusCode;
          if (errCode == null) {
            return ErrorEntity(code: -2, message: error.message);
          }
          final data = error.response?.data;
          String msgFrom(dynamic d) {
            if (d is Map && d['message'] != null)
              return d['message'].toString();
            return '';
          }

          switch (errCode) {
            case 400:
              return ErrorEntity(
                code: errCode,
                message: msgFrom(data).isEmpty
                    ? l10n.networkErr400
                    : msgFrom(data),
              );
            case 401:
              return ErrorEntity(
                code: errCode,
                message: msgFrom(data).isEmpty
                    ? l10n.networkErr401
                    : msgFrom(data),
              );
            case 403:
              return ErrorEntity(
                code: errCode,
                message: msgFrom(data).isEmpty
                    ? l10n.networkErr403
                    : msgFrom(data),
              );
            case 404:
              return ErrorEntity(code: errCode, message: l10n.networkErr404);
            case 405:
              return ErrorEntity(
                code: errCode,
                message: msgFrom(data).isEmpty
                    ? l10n.networkErr405
                    : msgFrom(data),
              );
            case 500:
              return ErrorEntity(code: errCode, message: l10n.networkErr500);
            case 502:
              return ErrorEntity(code: errCode, message: l10n.networkErr502);
            case 503:
              return ErrorEntity(
                code: errCode,
                message: msgFrom(data).isEmpty
                    ? l10n.networkErr503
                    : msgFrom(data),
              );
            case 505:
              return ErrorEntity(
                code: errCode,
                message: msgFrom(data).isEmpty
                    ? l10n.networkErr505
                    : msgFrom(data),
              );
            default:
              return ErrorEntity(code: errCode, message: msgFrom(data));
          }
        } on Exception catch (_) {
          return ErrorEntity(code: -1, message: l10n.networkErrUnknown);
        }
      default:
        return ErrorEntity(code: -1, message: error.message);
    }
  }
}

class ErrorEntity implements Exception {
  ErrorEntity({required this.code, this.message});

  int code;
  String? message;

  @override
  String toString() {
    if (message == null) return 'Exception';
    return 'Exception: code $code, $message';
  }
}

void logP(String message) {
  log(message, name: 'HttpUtils');
}

class _CustomLogInterceptor extends Interceptor {
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    logP('\n┌─────── Request ───────');
    logP('│ ${options.method.toUpperCase()} ${options.uri}');
    logP('│');
    logP('│ Headers:');
    options.headers.forEach((key, value) {
      logP('│   $key: $value');
    });

    if (options.data != null) {
      logP('│');
      logP('│ Request Body:');
      logP('│   ${_formatData(options.data)}');
    }

    if (options.queryParameters.isNotEmpty) {
      logP('│');
      logP('│ Query Parameters:');
      options.queryParameters.forEach((key, value) {
        logP('│   $key: $value');
      });
    }
    logP('└─────────────────────');

    super.onRequest(options, handler);
  }

  void onResponse(Response response, ResponseInterceptorHandler handler) {
    logP('\n┌─────── Response ───────');
    logP(
      '│ ${response.requestOptions.method.toUpperCase()} ${response.requestOptions.uri}',
    );
    logP('│ Status Code: ${response.statusCode}');
    logP('│');
    logP('│ Response Headers:');
    response.headers.forEach((key, values) {
      logP('│   $key: ${values.join(', ')}');
    });
    logP('│');
    logP('│ Response Body:');
    logP('│   ${_formatData(response.data)}');
    logP('└─────────────────────');

    super.onResponse(response, handler);
  }

  void onError(DioException err, ErrorInterceptorHandler handler) {
    logP('\n┌─────── Error ───────');
    logP(
      '│ ${(err.requestOptions?.method ?? '?').toUpperCase()} ${err.requestOptions?.uri ?? '?'}',
    );
    logP('│ Error Type: ${err.type}');
    logP('│ Error Message: ${err.message}');

    if (err.response != null) {
      logP('│ Status Code: ${err.response?.statusCode}');
      logP('│ Response Data:');
      logP('│   ${_formatData(err.response?.data)}');
    }
    logP('└─────────────────────');

    super.onError(err, handler);
  }

  String _formatData(dynamic data) {
    if (data == null) return 'null';
    if (data is String) return data;
    if (data is Map || data is List) {
      try {
        final encoder = JsonEncoder.withIndent('  ');
        return encoder.convert(data);
      } catch (e) {
        return data.toString();
      }
    }
    return data.toString();
  }
}
