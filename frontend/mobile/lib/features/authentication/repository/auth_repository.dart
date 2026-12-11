import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/storage/secure_storage_service.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthRepository {
  final AuthService service;
  final SecureStorageService storage;

  AuthRepository(this.service, this.storage);

  Future<UserModel> login(String email, String password) async {
    final data = await service.login(email, password);

    final user = UserModel.fromJson(Map<String, dynamic>.from(data['user']));

    await storage.saveTokens(data['accessToken'], data['refreshToken']);

    await storage.saveUser(jsonEncode(user.toJson()));

    return user;
  }

  Future<UserModel?> restoreSession() async {
    final refreshToken = await storage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      await storage.clearSession();
      return null;
    }

    final savedUserJson = await storage.getUser();

    UserModel? savedUser;

    if (savedUserJson != null) {
      try {
        savedUser = UserModel.fromJson(Map<String, dynamic>.from(jsonDecode(savedUserJson)));
      } catch (_) {
        savedUser = null;
      }
    }

    try {
      final data = await service.refresh(refreshToken);

      final userData = data['user'];

      final user = userData is Map ? UserModel.fromJson(Map<String, dynamic>.from(userData)) : savedUser;

      if (user == null) {
        await storage.clearSession();
        return null;
      }

      await storage.saveTokens(data['accessToken'], data['refreshToken']);

      await storage.saveUser(jsonEncode(user.toJson()));

      return user;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;

      if (statusCode == 401 || statusCode == 403) {
        await storage.clearSession();
        return null;
      }

      return savedUser;
    } catch (_) {
      return savedUser;
    }
  }

  Future<void> logout() async {
    final refreshToken = await storage.getRefreshToken();

    try {
      if (refreshToken != null) {
        await service.logout(refreshToken);
      }
    } finally {
      await storage.clearSession();
    }
  }
}
