import 'dart:convert';

class BaseResponse<T> {
  BaseResponse({required this.code, this.data, this.errorMsg});

  final int code;
  final T? data;
  final String? errorMsg;

  factory BaseResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    return BaseResponse<T>(
      code: (json['code'] as num).toInt(),
      data: json['data'] != null
          ? fromJsonT(json['data'] as Map<String, dynamic>)
          : null,
      errorMsg: json['error_msg'] != null ? json['error_msg'] as String : null,
    );
  }

  Map<String, dynamic> toJson(Map<String, dynamic> Function(T) toJsonT) => {
    'code': code,
    'data': data != null ? toJsonT(data as T) : null,
    'error_msg': errorMsg,
  };
}

BaseResponse<T> baseResponseFromJson<T>(
  String str,
  T Function(Map<String, dynamic>) fromJsonT,
) => BaseResponse<T>.fromJson(
  json.decode(str) as Map<String, dynamic>,
  fromJsonT,
);

String baseResponseToJson<T>(
  BaseResponse<T> data,
  Map<String, dynamic> Function(T) toJsonT,
) => json.encode(data.toJson(toJsonT));
