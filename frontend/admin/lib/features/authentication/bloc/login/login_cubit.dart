import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repository/auth_repository.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  final AuthRepository repository;

  LoginCubit(this.repository) : super(const LoginState());

  Future<void> login(String email, String password) async {
    emit(const LoginState(status: LoginStatus.loading));

    try {
      final user = await repository.login(email, password);

      if (user.role != 'ADMIN') {
        await repository.logout();
        emit(
          const LoginState(status: LoginStatus.error, error: 'You are not authorized to access the admin dashboard.'),
        );
        return;
      }

      emit(LoginState(status: LoginStatus.success, user: user));
    } catch (e) {
      final message = e.toString().contains('401') ? 'Invalid email or password.' : 'Login failed. Please try again.';

      emit(LoginState(status: LoginStatus.error, error: message));
    }
  }
}
