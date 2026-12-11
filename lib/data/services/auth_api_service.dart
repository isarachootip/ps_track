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
        _baseUrl =
            (baseUrl ?? ApiConfig.defaultBaseUrl).replaceAll(RegExp(r'/$'), '');

  static const String mobileCallbackScheme = 'pstrack';

  final http.Client _client;
  final String _baseUrl;

  String get baseUrl => _baseUrl;

  String get googleMobileStartUrl =>
      '$_baseUrl/api/auth/google/start?platform=mobile';

  String parseGoogleCallbackCode(String callbackUrl) {
    final uri = Uri.tryParse(callbackUrl);
    if (uri == null) {
      throw const AuthApiException(400, 'รูปแบบลิงก์ตอบกลับไม่ถูกต้อง');
    }
    final error = uri.queryParameters['error'];
    if (error != null && error.isNotEmpty) {
      throw AuthApiException(
        error == 'not_whitelisted' ? 403 : 400,
        _mapGoogleError(error),
      );
    }
    final code = uri.queryParameters['code']?.trim();
    if (code == null || code.isEmpty) {
      throw const AuthApiException(400, 'ไม่ได้รับรหัสยืนยันจาก Google');
    }
    return code;
  }

  Future<StoredAuthTokens> exchangeGoogleCode(String code) async {
    final json = await _postJson('/api/auth/google/exchange', {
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

  String _mapGoogleError(String code) {
    return switch (code) {
      'not_whitelisted' =>
        'บัญชี Google นี้ไม่ได้รับอนุญาตให้เข้าใช้งานระบบ (ไม่อยู่ใน Whitelist)',
      'cancelled' => 'ยกเลิกการเข้าสู่ระบบด้วย Google แล้ว',
      'invalid_state' => 'คำขอเข้าสู่ระบบหมดอายุ กรุณากดลองใหม่อีกครั้ง',
      'oauth_not_configured' =>
        'ยังไม่ได้ตั้งค่า Google OAuth บนเซิร์ฟเวอร์',
      _ => 'ไม่สามารถเข้าสู่ระบบด้วย Google ได้ กรุณาลองใหม่อีกครั้ง',
    };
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
