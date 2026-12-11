import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repository/auth_repository.dart';
import 'logout_state.dart';

class LogoutCubit extends Cubit<LogoutState> {
  final AuthRepository repository;

  LogoutCubit(this.repository) : super(const LogoutState());

  Future<void> logout() async {
    emit(const LogoutState(status: LogoutStatus.loading));

    try {
      await repository.logout();

      emit(const LogoutState(status: LogoutStatus.success));
    } catch (e) {
      emit(LogoutState(status: LogoutStatus.error, error: e.toString()));
    }
  }
}
