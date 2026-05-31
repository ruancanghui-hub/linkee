import 'package:get/get.dart';

import '../../core/services/user_service.dart';

class LoginController extends GetxController {
  LoginController(this._userService);

  final UserService _userService;

  Future<void> loginDemo() async {
    await _userService.loginDemo();
  }

  Future<String?> signIn(String email, String password) async {
    return _userService.signInWithSupabase(email: email, password: password);
  }

  Future<String?> signUp(String email, String password) async {
    return _userService.signUpWithSupabase(email: email, password: password);
  }
}
