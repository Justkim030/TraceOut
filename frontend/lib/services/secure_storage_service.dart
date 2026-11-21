import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();
  
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userIdKey = 'auth_user_id';
  static const _isAdminKey = 'auth_is_admin';
  static const _roleKey = 'auth_role';
  static const _rememberMeKey = 'auth_remember_me';
  
  Future<void> saveAuth(
    String accessToken,
    String userId,
    bool isAdmin, {
    String? role,
    String? refreshToken,
    bool rememberMe = false,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _userIdKey, value: userId);
    await _storage.write(key: _isAdminKey, value: isAdmin.toString());
    await _storage.write(key: _roleKey, value: role ?? (isAdmin ? 'admin' : 'renter'));
    await _storage.write(key: _rememberMeKey, value: rememberMe.toString());
    if (refreshToken != null) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  Future<Map<String?, String?>> getAuth() async {
    final token = await _storage.read(key: _accessTokenKey);
    final refreshToken = await _storage.read(key: _refreshTokenKey);
    final userId = await _storage.read(key: _userIdKey);
    final isAdminStr = await _storage.read(key: _isAdminKey);
    final role = await _storage.read(key: _roleKey);
    final rememberMeStr = await _storage.read(key: _rememberMeKey);
    return {
      'token': token,
      'refresh': refreshToken,
      'userId': userId,
      'isAdmin': isAdminStr,
      'role': role,
      'rememberMe': rememberMeStr,
    };
  }

  Future<void> clearAuth() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _userIdKey);
    await _storage.delete(key: _isAdminKey);
    await _storage.delete(key: _roleKey);
    await _storage.delete(key: _rememberMeKey);
  }

  Future<void> updateAccessToken(String accessToken) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
  }

  Future<void> saveValue(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  Future<String?> getValue(String key) async {
    return await _storage.read(key: key);
  }
}