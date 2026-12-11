import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repository/auth_repository.dart';
import 'session_state.dart';

class SessionCubit extends Cubit<SessionState> {
  final AuthRepository repository;

  SessionCubit(this.repository) : super(const SessionState());

  Future<void> restoreSession() async {
    emit(const SessionState(status: SessionStatus.loading));

    try {
      final user = await repository.restoreSession();

      if (user == null || user.role != 'ADMIN') {
        if (user != null) {
          await repository.logout();
        }

        emit(const SessionState(status: SessionStatus.unauthenticated));
        return;
      }

      emit(SessionState(status: SessionStatus.authenticated, user: user));
    } catch (_) {
      emit(const SessionState(status: SessionStatus.unauthenticated));
    }
  }
}
