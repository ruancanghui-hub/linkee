import 'package:dio/dio.dart';
import 'package:till365/infra/network/data/base_response.dart';
import 'package:till365/infra/network/http_utils.dart';

class BaseApi {
  static final HttpUtils _http = HttpUtils();

  static Future<BaseResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? params,
    Options? options,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final response = await _http.get(path, params: params, options: options);
    return BaseResponse<T>.fromJson(response as Map<String, dynamic>, fromJson);
  }

  static Future<BaseResponse<T>> post<T>(
    String path, {
    Map<String, dynamic>? params,
    Options? options,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final response = await _http.post(
      path,
      params: {'data': params},
      options: options,
    );
    return BaseResponse<T>.fromJson(response as Map<String, dynamic>, fromJson);
  }

  static Future<BaseResponse<T>> put<T>(
    String path, {
    Map<String, dynamic>? params,
    Options? options,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final response = await _http.put(path, params: params, options: options);
    return BaseResponse<T>.fromJson(response as Map<String, dynamic>, fromJson);
  }

  static Future<BaseResponse<T>> delete<T>(
    String path, {
    Map<String, dynamic>? params,
    Options? options,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final response = await _http.delete(path, params: params, options: options);
    return BaseResponse<T>.fromJson(response as Map<String, dynamic>, fromJson);
  }

  static Future<BaseResponse<T>> postForm<T>(
    String path, {
    Map<String, dynamic>? params,
    Options? options,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final response = await _http.postForm(
      path,
      params: params,
      options: options,
    );
    return BaseResponse<T>.fromJson(response as Map<String, dynamic>, fromJson);
  }
}
