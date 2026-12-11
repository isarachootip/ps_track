import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredAuthTokens {
  const StoredAuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.email,
    required this.role,
  });

  final String accessToken;
  final String refreshToken;
  final String email;
  final String role;
}

abstract class TokenStorage {
  Future<StoredAuthTokens?> read();
  Future<void> write(StoredAuthTokens tokens);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _kAccess = 'ps_track_access_token';
  static const _kRefresh = 'ps_track_refresh_token';
  static const _kEmail = 'ps_track_user_email';
  static const _kRole = 'ps_track_user_role';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredAuthTokens?> read() async {
    final access = await _storage.read(key: _kAccess);
    final refresh = await _storage.read(key: _kRefresh);
    final email = await _storage.read(key: _kEmail);
    final role = await _storage.read(key: _kRole);
    if (access == null || refresh == null || email == null) return null;
    return StoredAuthTokens(
      accessToken: access,
      refreshToken: refresh,
      email: email,
      role: role ?? 'USER',
    );
  }

  @override
  Future<void> write(StoredAuthTokens tokens) async {
    await Future.wait([
      _storage.write(key: _kAccess, value: tokens.accessToken),
      _storage.write(key: _kRefresh, value: tokens.refreshToken),
      _storage.write(key: _kEmail, value: tokens.email),
      _storage.write(key: _kRole, value: tokens.role),
    ]);
  }

  @override
  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _kAccess),
      _storage.delete(key: _kRefresh),
      _storage.delete(key: _kEmail),
      _storage.delete(key: _kRole),
    ]);
  }
}
