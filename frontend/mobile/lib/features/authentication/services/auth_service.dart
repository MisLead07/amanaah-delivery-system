import '../../../core/network/api_client.dart';

class AuthService {
  final ApiClient api;

  AuthService(this.api);

  Future<dynamic> login(String email, String password) async {
    final response = await api.dio.post('/auth/login', data: {'email': email, 'password': password});

    return response.data['data'];
  }

  Future<dynamic> refresh(String refreshToken) async {
    final response = await api.dio.post('/auth/refresh', data: {'refreshToken': refreshToken});

    return response.data['data'];
  }

  Future<void> logout(String refreshToken) async {
    await api.dio.post('/auth/logout', data: {'refreshToken': refreshToken});
  }
}
