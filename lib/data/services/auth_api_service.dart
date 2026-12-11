import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ps_track/data/services/api_config.dart';
import 'package:ps_track/data/services/token_storage.dart';

class AuthApiException implements Exception {
  const AuthApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class AuthApiService {
  AuthApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? ApiConfig.defaultBaseUrl).replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  String get baseUrl => _baseUrl;

  Future<void> requestOtp(String email) async {
    await _postJson('/api/auth/request-otp', {'email': email.trim().toLowerCase()});
  }

  Future<StoredAuthTokens> verifyOtp(String email, String code) async {
    final json = await _postJson('/api/auth/verify-otp', {
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
    });
    return _parseSession(json);
  }

  Future<StoredAuthTokens> refreshSession(String refreshToken) async {
    final json = await _postJson('/api/auth/refresh', {
      'refreshToken': refreshToken,
    });
    return _parseSession(json);
  }

  Future<void> logout(String? refreshToken) async {
    try {
      await _postJson('/api/auth/logout', {
        'refreshToken': ?refreshToken,
      });
    } catch (_) {
      // Ignore network errors during local logout.
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, Object?> body,
  ) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl$path'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthApiException(
        response.statusCode,
        (decoded['message'] as String?) ?? 'เชื่อมต่อเซิร์ฟเวอร์ไม่สำเร็จ',
      );
    }
    return decoded;
  }

  StoredAuthTokens _parseSession(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return StoredAuthTokens(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      email: user['email'] as String,
      role: (user['role'] as String?) ?? 'USER',
    );
  }
}
