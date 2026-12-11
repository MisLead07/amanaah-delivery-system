import '../../models/user_model.dart';

enum SessionStatus { initial, loading, authenticated, unauthenticated }

class SessionState {
  final SessionStatus status;
  final UserModel? user;

  const SessionState({this.status = SessionStatus.initial, this.user});
}
