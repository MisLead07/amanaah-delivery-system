import 'package:admin/features/authentication/models/user_model.dart';
import 'package:admin/features/authentication/services/auth_service.dart';

import '../../../core/storage/secure_storage_service.dart';

class AuthRepository {
  final AuthService service;
  final SecureStorageService storage;

  AuthRepository(this.service, this.storage);

  Future<UserModel> login(String email, String password) async {
    final data = await service.login(email, password);

    await storage.saveTokens(data['accessToken'], data['refreshToken']);

    return UserModel.fromJson(data['user']);
  }

  Future<UserModel?> restoreSession() async {
    final refreshToken = await storage.getRefreshToken();

    if (refreshToken == null) return null;

    try {
      final data = await service.refresh(refreshToken);

      await storage.saveTokens(data['accessToken'], data['refreshToken']);

      return UserModel.fromJson(data['user']);
    } catch (_) {
      await storage.clearTokens();
      return null;
    }
  }

  Future<void> logout() async {
    final refreshToken = await storage.getRefreshToken();

    try {
      if (refreshToken != null) {
        await service.logout(refreshToken);
      }
    } catch (_) {
    } finally {
      await storage.clearTokens();
    }
  }
}
