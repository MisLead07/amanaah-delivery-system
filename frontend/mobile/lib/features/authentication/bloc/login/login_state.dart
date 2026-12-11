import 'package:mobile/features/authentication/models/user_model.dart';

enum LoginStatus { initial, loading, success, error }

class LoginState {
  final LoginStatus status;
  final UserModel? user;
  final String? error;

  const LoginState({this.status = LoginStatus.initial, this.user, this.error});
}
