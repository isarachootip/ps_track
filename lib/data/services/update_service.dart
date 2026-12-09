import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:ps_track/domain/logic/version_utils.dart';

class AppVersionInfo {
  const AppVersionInfo({
    required this.version,
    required this.buildNumber,
  });

  final String version;
  final String buildNumber;

  String get displayLabel => 'v$version ($buildNumber)';
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    this.releaseNotes,
    this.downloadUrl,
  });

  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final String? releaseNotes;
  final String? downloadUrl;
}

class UpdateCheckException implements Exception {
  const UpdateCheckException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const String repoOwner = 'isarachootip';
  static const String repoName = 'ps_track';
  static const String latestReleaseEndpoint =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';

  final http.Client _client;

  Future<AppVersionInfo> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return AppVersionInfo(
        version: info.version,
        buildNumber: info.buildNumber,
      );
    } catch (_) {
      return const AppVersionInfo(version: '1.1.0', buildNumber: '2');
    }
  }

  Future<UpdateCheckResult> checkForUpdate() async {
    final current = await getCurrentVersion();
    final http.Response response;
    try {
      response = await _client.get(
        Uri.parse(latestReleaseEndpoint),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'put-and-track-android',
        },
      ).timeout(const Duration(seconds: 8));
    } catch (_) {
      throw const UpdateCheckException(
        'ไม่สามารถเชื่อมต่ออินเทอร์เน็ตเพื่อตรวจสอบเวอร์ชันได้',
      );
    }

    if (response.statusCode == 404) {
      return UpdateCheckResult(
        currentVersion: current.version,
        latestVersion: current.version,
        hasUpdate: false,
      );
    }

    if (response.statusCode != 200) {
      throw UpdateCheckException(
        'ตรวจสอบเวอร์ชันไม่สำเร็จ (HTTP ${response.statusCode})',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?>) {
      throw const UpdateCheckException('ข้อมูลเวอร์ชันจากเซิร์ฟเวอร์ไม่ถูกต้อง');
    }

    final tagName = decoded['tag_name'] is String
        ? (decoded['tag_name']! as String)
        : current.version;
    final body = decoded['body'] is String ? (decoded['body']! as String) : null;
    final htmlUrl =
        decoded['html_url'] is String ? (decoded['html_url']! as String) : null;

    String? apkUrl;
    final assets = decoded['assets'];
    if (assets is List<Object?>) {
      for (final asset in assets) {
        if (asset is Map<String, Object?>) {
          final name = asset['name'];
          final url = asset['browser_download_url'];
          if (name is String &&
              name.toLowerCase().endsWith('.apk') &&
              url is String) {
            apkUrl = url;
            break;
          }
        }
      }
    }

    final latestClean = tagName.replaceFirst(RegExp(r'^[vV]'), '');
    final hasUpdate = VersionUtils.isNewerVersion(
      current: current.version,
      latest: latestClean,
    );

    return UpdateCheckResult(
      currentVersion: current.version,
      latestVersion: latestClean,
      hasUpdate: hasUpdate,
      releaseNotes: body,
      downloadUrl: apkUrl ?? htmlUrl,
    );
  }
}
