import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  Future<void> saveTokens(String access, String refresh) async {
    await _storage.write(key: 'accessToken', value: access);
    await _storage.write(key: 'refreshToken', value: refresh);
  }

  Future<String?> getAccessToken() => _storage.read(key: 'accessToken');

  Future<String?> getRefreshToken() => _storage.read(key: 'refreshToken');

  Future<void> clearTokens() => _storage.deleteAll();
}
