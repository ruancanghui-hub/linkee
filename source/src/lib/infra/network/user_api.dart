import 'package:lianji/infra/network/base_api.dart';
import 'package:lianji/infra/network/data/base_response.dart';
import 'package:lianji/infra/network/data/user_info.dart';

class UserAPI {
  static Future<BaseResponse<UserInfo>> login(String username, String password) async {
    final params = <String, dynamic>{
      'username': username,
      'password': password,
    };
    return BaseApi.post<UserInfo>(
      'login/',
      params: params,
      fromJson: UserInfo.fromJson,
    );
  }
}
