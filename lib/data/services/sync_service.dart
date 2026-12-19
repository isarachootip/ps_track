import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/personal_template_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/api_config.dart';
import 'package:ps_track/data/services/auth_api_service.dart';
import 'package:ps_track/data/services/sync_codec.dart';
import 'package:ps_track/data/services/token_storage.dart';

class SyncResult {
  const SyncResult({
    required this.pulledTasks,
    required this.pulledNotes,
    required this.serverTime,
    this.pulledTemplates = 0,
    this.templatesSynced = false,
  });

  final int pulledTasks;
  final int pulledNotes;
  final int pulledTemplates;
  final bool templatesSynced;
  final DateTime serverTime;
}

class SyncService {
  SyncService({
    required AppDatabase appDatabase,
    required TaskRepository taskRepository,
    required NoteRepository noteRepository,
    PersonalTemplateRepository? personalTemplateRepository,
    required TokenStorage tokenStorage,
    required AuthApiService authApiService,
    http.Client? client,
    String? baseUrl,
  })  : _db = appDatabase,
        _taskRepo = taskRepository,
        _noteRepo = noteRepository,
        _templateRepo = personalTemplateRepository,
        _tokens = tokenStorage,
        _authApi = authApiService,
        _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? ApiConfig.defaultBaseUrl)
            .replaceAll(RegExp(r'/$'), '');

  static const _lastSyncedKey = 'last_synced_at';

  final AppDatabase _db;
  final TaskRepository _taskRepo;
  final NoteRepository _noteRepo;
  final PersonalTemplateRepository? _templateRepo;
  final TokenStorage _tokens;
  final AuthApiService _authApi;
  final http.Client _client;
  final String _baseUrl;

  Future<SyncResult?> syncNow() async {
    var tokens = await _tokens.read();
    if (tokens == null) return null;

    final lastSyncedRaw = await _db.getSyncMeta(_lastSyncedKey);
    final lastSynced =
        lastSyncedRaw != null ? DateTime.tryParse(lastSyncedRaw) : null;

    final dirtyTasks = await _taskRepo.getModifiedSince(lastSynced);
    final dirtyNotes = await _noteRepo.getModifiedSince(lastSynced);

    final body = jsonEncode({
      'lastSyncedAt': lastSynced?.toUtc().toIso8601String(),
      'tasks': dirtyTasks.map(SyncCodec.taskToWire).toList(),
      'notes': dirtyNotes.map(SyncCodec.noteToWire).toList(),
    });

    var response = await _sendSync(tokens.accessToken, body);
    if (response.statusCode == 401) {
      tokens = await _authApi.refreshSession(tokens.refreshToken);
      await _tokens.write(tokens);
      response = await _sendSync(tokens.accessToken, body);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthApiException(
        response.statusCode,
        'ซิงค์ข้อมูลไม่สำเร็จ (${response.statusCode})',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final serverTime = DateTime.parse(decoded['serverTime'] as String);
    final pulledTasks = (decoded['tasks'] as List<dynamic>)
        .map((e) => SyncCodec.taskFromWire(e as Map<String, dynamic>))
        .toList();
    final pulledNotes = (decoded['notes'] as List<dynamic>)
        .map((e) => SyncCodec.noteFromWire(e as Map<String, dynamic>))
        .toList();

    if (pulledTasks.isNotEmpty) {
      await _taskRepo.upsertTasksBatch(pulledTasks);
    }
    if (pulledNotes.isNotEmpty) {
      await _noteRepo.upsertNotesBatch(pulledNotes);
    }

    var pulledTemplatesCount = 0;
    var templatesSynced = false;
    if (_templateRepo != null && decoded['personalTemplates'] is List<dynamic>) {
      final pulledTemplates = (decoded['personalTemplates'] as List<dynamic>)
          .map(
            (e) => SyncCodec.personalTemplateFromWire(e as Map<String, dynamic>),
          )
          .toList();
      await _templateRepo.replaceAllTemplates(pulledTemplates);
      pulledTemplatesCount = pulledTemplates.length;
      templatesSynced = true;
    }

    await _db.setSyncMeta(_lastSyncedKey, serverTime.toUtc().toIso8601String());

    return SyncResult(
      pulledTasks: pulledTasks.length,
      pulledNotes: pulledNotes.length,
      pulledTemplates: pulledTemplatesCount,
      templatesSynced: templatesSynced,
      serverTime: serverTime,
    );
  }

  Future<http.Response> _sendSync(String accessToken, String body) {
    return _client.post(
      Uri.parse('$_baseUrl/api/sync'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: body,
    );
  }
}
