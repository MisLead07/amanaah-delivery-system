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

      emit(
        SessionState(status: user == null ? SessionStatus.unauthenticated : SessionStatus.authenticated, user: user),
      );
    } catch (_) {
      emit(const SessionState(status: SessionStatus.unauthenticated));
    }
  }
}
