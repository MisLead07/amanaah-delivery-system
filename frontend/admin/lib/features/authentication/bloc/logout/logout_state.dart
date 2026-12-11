enum LogoutStatus { initial, loading, success, error }

class LogoutState {
  final LogoutStatus status;
  final String? error;

  const LogoutState({this.status = LogoutStatus.initial, this.error});
}
