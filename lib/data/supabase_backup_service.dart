import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/dates.dart';
import 'backup_service.dart';
import 'settings_repository.dart';

enum SupabaseProblem {
  noInternet,
  wrongPassword,

  /// The anon / publishable key was refused (not the password).
  invalidKey,
  sessionExpired,
  notConfigured,
  bucketMissingOrDenied,
  tooLarge,
  server,
  unknown,
}

class SupabaseException implements Exception {
  const SupabaseException(this.problem);

  final SupabaseProblem problem;

  @override
  String toString() => 'SupabaseException($problem)';
}

class SupabaseConfig {
  const SupabaseConfig._({
    required this.url,
    required this.anonKey,
    required this.email,
  });

  factory SupabaseConfig.normalized({
    required String url,
    required String anonKey,
    required String email,
  }) {
    // The dashboard shows ".../rest/v1/" on the Data API page; users paste it
    // as is. Keep only the project address.
    var cleanUrl = url.trim();
    while (true) {
      final before = cleanUrl;
      while (cleanUrl.endsWith('/')) {
        cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
      }
      cleanUrl = cleanUrl.replaceFirst(_apiSuffix, '');
      if (cleanUrl == before) break;
    }
    return SupabaseConfig._(
      url: cleanUrl,
      anonKey: anonKey.trim(),
      email: email.trim(),
    );
  }

  static final RegExp _apiSuffix = RegExp(r'/(rest|auth|storage)/v1$', caseSensitive: false);

  static const SupabaseConfig empty =SupabaseConfig._(url: '', anonKey: '', email: '');

  final String url;
  final String anonKey;
  final String email;

  bool get isValid {
    if (!url.startsWith('https://')) return false;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;
    if (anonKey.isEmpty) return false;
    if (!email.contains('@') || email.length < 3) return false;
    return true;
  }

  @override
  String toString() => 'SupabaseConfig(configured: $isValid)';
}

class OnlineBackup {
  const OnlineBackup({
    required this.name,
    this.createdAt,
    this.sizeBytes,
  });

  final String name;
  final DateTime? createdAt;
  final int? sizeBytes;
}

/// REST client for Supabase Auth + Storage (`backups` private bucket).
class SupabaseBackupService {
  SupabaseBackupService({
    required this._client,
    required this._settings,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String bucket = 'backups';
  static const String latestFileName = 'latest.json';
  static const int maxDatedCopies = 14;
  static const Duration requestTimeout = Duration(seconds: 30);

  final http.Client _client;
  final SettingsRepository _settings;
  final DateTime Function() _clock;

  String? _accessToken;
  DateTime? _accessExpiresAt;

  Future<SupabaseConfig> loadConfig() async {
    final url = await _settings.get(BackupService.supabaseUrlKey) ?? '';
    final anonKey = await _settings.get(BackupService.supabaseAnonKeyKey) ?? '';
    final email = await _settings.get(BackupService.supabaseEmailKey) ?? '';
    return SupabaseConfig.normalized(url: url, anonKey: anonKey, email: email);
  }

  Future<void> saveConfig(SupabaseConfig config) async {
    final norm = SupabaseConfig.normalized(
      url: config.url,
      anonKey: config.anonKey,
      email: config.email,
    );
    await _settings.set(BackupService.supabaseUrlKey, norm.url);
    await _settings.set(BackupService.supabaseAnonKeyKey, norm.anonKey);
    await _settings.set(BackupService.supabaseEmailKey, norm.email);
  }

  Future<bool> hasSession() async {
    if (_accessToken != null) return true;
    final token = await _settings.get(BackupService.supabaseRefreshTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<DateTime?> lastOnlineBackup() async {
    final raw = await _settings.get(BackupService.lastOnlineBackupKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return Dates.fromDb(raw.trim());
    } catch (_) {
      return null;
    }
  }

  Future<void> signIn(String password) async {
    final config = await loadConfig();
    if (!config.isValid) {
      throw const SupabaseException(SupabaseProblem.notConfigured);
    }
    final res = await _send(() => _client.post(
      Uri.parse('${config.url}/auth/v1/token?grant_type=password'),
      headers: {
        'apikey': config.anonKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': config.email, 'password': password}),
    ));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _applyAuthResponse(res.body);
      return;
    }
    if (_isKeyProblem(res)) {
      throw const SupabaseException(SupabaseProblem.invalidKey);
    }
    if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 422) {
      throw const SupabaseException(SupabaseProblem.wrongPassword);
    }
    if (res.statusCode >= 500) {
      throw const SupabaseException(SupabaseProblem.server);
    }
    throw const SupabaseException(SupabaseProblem.unknown);
  }

  /// Supabase answers a wrong or missing key with "Invalid API key" /
  /// "No API key found in request"; a wrong password gives a different text.
  bool _isKeyProblem(http.Response res) {
    if (res.statusCode < 400 || res.statusCode >= 500) return false;
    final body = res.body.toLowerCase();
    return body.contains('api key') || body.contains('apikey');
  }

  Future<void> signOut() async {
    _accessToken = null;
    _accessExpiresAt = null;
    await _settings.set(BackupService.supabaseRefreshTokenKey, '');
  }

  Future<void> upload(String json, {DateTime? day}) async {
    final now = _clock();
    final d = day ?? DateTime(now.year, now.month, now.day);
    final payload = utf8.encode(json);
    final datedName = BackupService.fileName(d);

    await _uploadObject(latestFileName, payload);
    await _uploadObject(datedName, payload);

    await _settings.set(BackupService.lastOnlineBackupKey, Dates.toDb(d));

    try {
      await _pruneOldDatedCopies();
    } catch (_) {
      // Pruning is best-effort; upload already succeeded.
    }
  }

  Future<List<OnlineBackup>> list() async {
    final res = await _authedRequest((config, token) => _client.post(
      Uri.parse('${config.url}/storage/v1/object/list/$bucket'),
      headers: {
        'Authorization': 'Bearer $token',
        'apikey': config.anonKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'prefix': '',
        'limit': 100,
        'sortBy': {'column': 'created_at', 'order': 'desc'},
      }),
    ));
    _throwIfStorageError(res);

    final Object? decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      return const [];
    }
    if (decoded is! List<Object?>) return const [];

    final out = <OnlineBackup>[];
    for (final item in decoded) {
      if (item is! Map<String, Object?>) continue;
      final name = item['name'];
      if (name is! String || name.isEmpty || name.endsWith('/')) continue;
      // Supabase list returns folders with null id and null metadata.
      if (item['id'] == null && item['metadata'] == null) continue;
      final createdRaw = item['created_at'];
      final createdAt = createdRaw is String ? DateTime.tryParse(createdRaw) : null;
      final meta = item['metadata'];
      final size = meta is Map<String, Object?> && meta['size'] is num
          ? (meta['size']! as num).toInt()
          : null;
      out.add(OnlineBackup(name: name, createdAt: createdAt, sizeBytes: size));
    }
    return out;
  }

  Future<String> download(String name) async {
    final encoded = Uri.encodeComponent(name);
    final res = await _authedRequest((config, token) => _client.get(
      Uri.parse('${config.url}/storage/v1/object/authenticated/$bucket/$encoded'),
      headers: {
        'Authorization': 'Bearer $token',
        'apikey': config.anonKey,
      },
    ));
    _throwIfStorageError(res);
    return utf8.decode(res.bodyBytes);
  }

  Future<void> _uploadObject(String name, List<int> bytes) async {
    final encoded = Uri.encodeComponent(name);
    final res = await _authedRequest((config, token) => _client.post(
      Uri.parse('${config.url}/storage/v1/object/$bucket/$encoded'),
      headers: {
        'Authorization': 'Bearer $token',
        'apikey': config.anonKey,
        'x-upsert': 'true',
        'Content-Type': 'application/json',
      },
      body: bytes,
    ));
    _throwIfStorageError(res);
  }

  Future<void> _pruneOldDatedCopies() async {
    final all = await list();
    final dated = all
        .where(
          (b) =>
              b.name != latestFileName &&
              b.name.startsWith('Gayatri-Handicraft-backup-') &&
              b.name.endsWith('.json'),
        )
        .toList();
    if (dated.length <= maxDatedCopies) return;
    // The date is in the file name (yyyy-MM-dd), so sorting by name is exact;
    // created_at does not change when a same-day backup is replaced.
    dated.sort((a, b) => b.name.compareTo(a.name));
    final toDelete = dated.skip(maxDatedCopies).map((b) => b.name).toList();
    if (toDelete.isEmpty) return;

    await _authedRequest((config, token) => _client.delete(
      Uri.parse('${config.url}/storage/v1/object/$bucket'),
      headers: {
        'Authorization': 'Bearer $token',
        'apikey': config.anonKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'prefixes': toDelete}),
    ));
  }

  Future<http.Response> _authedRequest(
    Future<http.Response> Function(SupabaseConfig config, String token) send,
  ) async {
    final config = await loadConfig();
    if (!config.isValid) {
      throw const SupabaseException(SupabaseProblem.notConfigured);
    }
    var token = await _getAccessToken(config);
    var res = await _send(() => send(config, token));
    if (res.statusCode == 401) {
      token = await _getAccessToken(config, forceRefresh: true);
      res = await _send(() => send(config, token));
    }
    return res;
  }

  Future<String> _getAccessToken(SupabaseConfig config, {bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _accessToken != null &&
        (_accessExpiresAt == null || _clock().isBefore(_accessExpiresAt!))) {
      return _accessToken!;
    }
    final refreshToken = await _settings.get(BackupService.supabaseRefreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const SupabaseException(SupabaseProblem.sessionExpired);
    }
    final res = await _send(() => _client.post(
      Uri.parse('${config.url}/auth/v1/token?grant_type=refresh_token'),
      headers: {
        'apikey': config.anonKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'refresh_token': refreshToken}),
    ));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _applyAuthResponse(res.body);
      return _accessToken!;
    }
    if (_isKeyProblem(res)) {
      // The key is wrong, not the session: keep the refresh token.
      throw const SupabaseException(SupabaseProblem.invalidKey);
    }
    if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 403) {
      _accessToken = null;
      _accessExpiresAt = null;
      await _settings.set(BackupService.supabaseRefreshTokenKey, '');
      throw const SupabaseException(SupabaseProblem.sessionExpired);
    }
    if (res.statusCode >= 500) {
      throw const SupabaseException(SupabaseProblem.server);
    }
    throw const SupabaseException(SupabaseProblem.unknown);
  }

  Future<void> _applyAuthResponse(String body) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      throw const SupabaseException(SupabaseProblem.unknown);
    }
    if (decoded is! Map<String, Object?>) {
      throw const SupabaseException(SupabaseProblem.unknown);
    }
    final access = decoded['access_token'];
    final refresh = decoded['refresh_token'];
    if (access is! String || access.isEmpty || refresh is! String || refresh.isEmpty) {
      throw const SupabaseException(SupabaseProblem.unknown);
    }
    final expiresIn = decoded['expires_in'] is int ? decoded['expires_in']! as int : 3600;
    _accessToken = access;
    _accessExpiresAt = _clock().add(Duration(seconds: expiresIn > 60 ? expiresIn - 30 : expiresIn));
    await _settings.set(BackupService.supabaseRefreshTokenKey, refresh);
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(requestTimeout);
    } on SocketException {
      throw const SupabaseException(SupabaseProblem.noInternet);
    } on TimeoutException {
      throw const SupabaseException(SupabaseProblem.noInternet);
    } on http.ClientException {
      throw const SupabaseException(SupabaseProblem.noInternet);
    }
  }

  void _throwIfStorageError(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    if (res.statusCode == 401) {
      throw const SupabaseException(SupabaseProblem.sessionExpired);
    }
    if (res.statusCode == 403 || res.statusCode == 404) {
      throw const SupabaseException(SupabaseProblem.bucketMissingOrDenied);
    }
    if (res.statusCode == 413) {
      throw const SupabaseException(SupabaseProblem.tooLarge);
    }
    if (res.statusCode >= 500) {
      throw const SupabaseException(SupabaseProblem.server);
    }
    // Supabase sometimes returns 400 with "Bucket not found" in JSON.
    if (res.statusCode == 400 && res.body.toLowerCase().contains('bucket')) {
      throw const SupabaseException(SupabaseProblem.bucketMissingOrDenied);
    }
    throw const SupabaseException(SupabaseProblem.unknown);
  }
}
