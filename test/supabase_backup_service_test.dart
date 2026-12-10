import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/report_repository.dart';
import 'package:purse_manager/data/settings_repository.dart';
import 'package:purse_manager/data/supabase_backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  const fakeUrl = 'https://example.supabase.co';
  const fakeKey = 'fake-anon-key';
  const fakeEmail = 'owner@example.com';

  late Database db;
  late SettingsRepository settings;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    settings = SettingsRepository(db);
  });

  tearDown(() async => db.close());

  Future<void> seedConfig({bool withRefresh = false}) async {
    await settings.set(BackupService.supabaseUrlKey, fakeUrl);
    await settings.set(BackupService.supabaseAnonKeyKey, fakeKey);
    await settings.set(BackupService.supabaseEmailKey, fakeEmail);
    if (withRefresh) {
      await settings.set(BackupService.supabaseRefreshTokenKey, 'refresh-1');
    }
  }

  group('SupabaseConfig', () {
    test('validates https, trims trailing slash, and hides secrets in toString', () {
      final norm = SupabaseConfig.normalized(
        url: '  https://example.supabase.co///  ',
        anonKey: '  fake-key  ',
        email: '  owner@example.com ',
      );
      expect(norm.url, 'https://example.supabase.co');
      expect(norm.anonKey, 'fake-key');
      expect(norm.email, 'owner@example.com');
      expect(norm.isValid, isTrue);
      expect(norm.toString(), isNot(contains('fake-key')));
      expect(norm.toString(), isNot(contains('owner@example.com')));

      expect(
        SupabaseConfig.normalized(
          url: 'http://example.supabase.co',
          anonKey: fakeKey,
          email: fakeEmail,
        ).isValid,
        isFalse,
      );
      expect(
        SupabaseConfig.normalized(url: fakeUrl, anonKey: '', email: fakeEmail).isValid,
        isFalse,
      );
      expect(
        SupabaseConfig.normalized(url: fakeUrl, anonKey: fakeKey, email: 'invalid').isValid,
        isFalse,
      );
    });
  });

  group('SupabaseConfig pasted URLs', () {
    test('drops /rest/v1, /auth/v1, /storage/v1 and trailing slashes', () {
      for (final pasted in [
        'https://example.supabase.co/rest/v1/',
        'https://example.supabase.co/rest/v1',
        'https://example.supabase.co/auth/v1/',
        'https://example.supabase.co/storage/v1//',
        'HTTPS://example.supabase.co/REST/V1/',
        '  https://example.supabase.co/  ',
      ]) {
        final norm = SupabaseConfig.normalized(url: pasted, anonKey: fakeKey, email: fakeEmail);
        expect(norm.url.toLowerCase(), 'https://example.supabase.co', reason: pasted);
      }
    });
  });

  test('Android auto-backup is switched off (tokens must not leave the phone)', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
  });

  group('SupabaseBackupService auth & storage', () {
    test('signIn sends exact request, saves refresh token, never saves password', () async {
      await seedConfig();
      http.Request? captured;
      final service = SupabaseBackupService(
        client: MockClient((req) async {
          captured = req;
          return http.Response(
            jsonEncode({
              'access_token': 'acc-1',
              'refresh_token': 'ref-1',
              'expires_in': 3600,
            }),
            200,
          );
        }),
        settings: settings,
      );

      await service.signIn('secret-pass');
      expect(captured!.method, 'POST');
      expect(captured!.url.toString(), '$fakeUrl/auth/v1/token?grant_type=password');
      expect(captured!.headers['apikey'], fakeKey);
      expect(jsonDecode(captured!.body), {'email': fakeEmail, 'password': 'secret-pass'});
      expect(await settings.get(BackupService.supabaseRefreshTokenKey), 'ref-1');

      final allSettings = await db.query('settings');
      expect(jsonEncode(allSettings), isNot(contains('secret-pass')));
      expect(await service.hasSession(), isTrue);
    });

    test('wrong password throws SupabaseProblem.wrongPassword', () async {
      await seedConfig();
      final service = SupabaseBackupService(
        client: MockClient((_) async => http.Response('{"error":"invalid_grant"}', 400)),
        settings: settings,
      );
      expect(
        () => service.signIn('wrong'),
        throwsA(
          isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.wrongPassword),
        ),
      );
    });

    test('a refused key is reported as invalidKey, not as a wrong password', () async {
      await seedConfig();
      for (final body in [
        '{"message":"Invalid API key","hint":"Double check your key."}',
        '{"message":"No API key found in request"}',
      ]) {
        final service = SupabaseBackupService(
          client: MockClient((_) async => http.Response(body, 401)),
          settings: settings,
        );
        expect(
          () => service.signIn('whatever'),
          throwsA(
            isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.invalidKey),
          ),
        );
      }
      // A plain 400 invalid_credentials is still a wrong password.
      final wrong = SupabaseBackupService(
        client: MockClient(
          (_) async => http.Response('{"error_code":"invalid_credentials"}', 400),
        ),
        settings: settings,
      );
      expect(
        () => wrong.signIn('x'),
        throwsA(
          isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.wrongPassword),
        ),
      );
    });

    test('a refused key during refresh keeps the saved refresh token', () async {
      await seedConfig(withRefresh: true);
      final service = SupabaseBackupService(
        client: MockClient((_) async => http.Response('{"message":"Invalid API key"}', 401)),
        settings: settings,
      );
      await expectLater(
        service.list(),
        throwsA(
          isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.invalidKey),
        ),
      );
      expect(await settings.get(BackupService.supabaseRefreshTokenKey), 'refresh-1');
    });

    test('refresh saves new token and 401 triggers refresh + retry once', () async {
      await seedConfig(withRefresh: true);
      var storageCalls = 0;
      var refreshCalls = 0;
      final service = SupabaseBackupService(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/auth/v1/token')) {
            refreshCalls++;
            final body = jsonDecode(req.body) as Map<String, Object?>;
            expect(body['refresh_token'], refreshCalls == 1 ? 'refresh-1' : 'refresh-2');
            return http.Response(
              jsonEncode({
                'access_token': 'acc-$refreshCalls',
                'refresh_token': 'refresh-${refreshCalls + 1}',
                'expires_in': 3600,
              }),
              200,
            );
          }
          storageCalls++;
          if (storageCalls == 1) {
            return http.Response('{"error":"unauthorized"}', 401);
          }
          expect(req.headers['Authorization'], 'Bearer acc-2');
          return http.Response('[]', 200);
        }),
        settings: settings,
      );

      final items = await service.list();
      expect(items, isEmpty);
      expect(refreshCalls, 2);
      expect(storageCalls, 2);
      expect(await settings.get(BackupService.supabaseRefreshTokenKey), 'refresh-3');
    });

    test('refresh failure throws sessionExpired and clears refresh token', () async {
      await seedConfig(withRefresh: true);
      final service = SupabaseBackupService(
        client: MockClient((_) async => http.Response('{"error":"invalid_grant"}', 400)),
        settings: settings,
      );
      await expectLater(
        service.list(),
        throwsA(
          isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.sessionExpired),
        ),
      );
      expect(await settings.get(BackupService.supabaseRefreshTokenKey), '');
    });

    test('upload sends both files, sets last_online_backup only after both succeed, and prunes >14', () async {
      await seedConfig(withRefresh: true);
      final requests = <http.Request>[];
      final datedFiles = [
        for (var i = 1; i <= 16; i++)
          {
            'name': 'Gayatri-Handicraft-backup-2026-12-${i.toString().padLeft(2, '0')}.json',
            'id': 'id-$i',
            'created_at': '2026-12-${i.toString().padLeft(2, '0')}T10:00:00Z',
            'metadata': {'size': 1234},
          },
      ];
      final service = SupabaseBackupService(
        client: MockClient((req) async {
          requests.add(req);
          if (req.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({'access_token': 'acc-1', 'refresh_token': 'ref-2', 'expires_in': 3600}),
              200,
            );
          }
          if (req.url.path.endsWith('/object/list/backups')) {
            return http.Response(
              jsonEncode([
                {'name': 'latest.json', 'id': 'id-0', 'metadata': {'size': 1234}},
                ...datedFiles.reversed,
              ]),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
        settings: settings,
      );

      await service.upload('{"test":1}', day: DateTime(2026, 12, 10));

      final uploads = requests.where((r) => r.method == 'POST' && r.url.path.contains('/object/backups/')).toList();
      expect(uploads.map((r) => r.url.path), [
        '/storage/v1/object/backups/latest.json',
        '/storage/v1/object/backups/Gayatri-Handicraft-backup-2026-12-10.json',
      ]);
      for (final u in uploads) {
        expect(u.headers['x-upsert'], 'true');
        expect(u.headers['Authorization'], 'Bearer acc-1');
        expect(u.headers['apikey'], fakeKey);
      }

      expect(await service.lastOnlineBackup(), DateTime(2026, 12, 10));

      final deletes = requests.where((r) => r.method == 'DELETE').toList();
      expect(deletes, hasLength(1));
      final deletedPrefixes = (jsonDecode(deletes.single.body) as Map<String, Object?>)['prefixes']! as List<Object?>;
      expect(deletedPrefixes, hasLength(2));
      expect(deletedPrefixes, isNot(contains('latest.json')));
    });

    test('prune keeps the 14 newest by file name even if created_at is out of order', () async {
      await seedConfig(withRefresh: true);
      final requests = <http.Request>[];
      // created_at is deliberately the opposite of the file-name date.
      final dated = [
        for (var i = 1; i <= 16; i++)
          {
            'name': 'Gayatri-Handicraft-backup-2026-12-${i.toString().padLeft(2, '0')}.json',
            'id': 'id-$i',
            'created_at': '2026-12-${(17 - i).toString().padLeft(2, '0')}T10:00:00Z',
            'metadata': {'size': 10},
          },
      ];
      final service = SupabaseBackupService(
        client: MockClient((req) async {
          requests.add(req);
          if (req.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({'access_token': 'acc', 'refresh_token': 'ref-2', 'expires_in': 3600}),
              200,
            );
          }
          if (req.url.path.endsWith('/object/list/backups')) {
            return http.Response(jsonEncode(dated), 200);
          }
          return http.Response('{}', 200);
        }),
        settings: settings,
      );

      await service.upload('{}', day: DateTime(2026, 12, 16));

      final delete = requests.singleWhere((r) => r.method == 'DELETE');
      final prefixes = (jsonDecode(delete.body) as Map<String, Object?>)['prefixes']! as List<Object?>;
      expect(prefixes, [
        'Gayatri-Handicraft-backup-2026-12-02.json',
        'Gayatri-Handicraft-backup-2026-12-01.json',
      ]);
    });

    test('second upload failure does not set last_online_backup; prune failure does not fail upload', () async {
      await seedConfig(withRefresh: true);
      final failSecond = SupabaseBackupService(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({'access_token': 'acc-1', 'refresh_token': 'ref-2', 'expires_in': 3600}),
              200,
            );
          }
          if (req.url.path.endsWith('/latest.json')) return http.Response('{}', 200);
          return http.Response('{}', 500);
        }),
        settings: settings,
      );
      await expectLater(
        failSecond.upload('{}', day: DateTime(2026, 12, 10)),
        throwsA(isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.server)),
      );
      expect(await failSecond.lastOnlineBackup(), isNull);

      final pruneFails = SupabaseBackupService(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({'access_token': 'acc-1', 'refresh_token': 'ref-3', 'expires_in': 3600}),
              200,
            );
          }
          if (req.url.path.endsWith('/object/list/backups')) {
            return http.Response('err', 500);
          }
          return http.Response('{}', 200);
        }),
        settings: settings,
      );
      await pruneFails.upload('{}', day: DateTime(2026, 12, 10));
      expect(await pruneFails.lastOnlineBackup(), DateTime(2026, 12, 10));
    });

    test('list skips folders/junk and download URL-encodes name', () async {
      await seedConfig(withRefresh: true);
      Uri? downloadedUri;
      final service = SupabaseBackupService(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({'access_token': 'acc-1', 'refresh_token': 'ref-2', 'expires_in': 3600}),
              200,
            );
          }
          if (req.url.path.endsWith('/object/list/backups')) {
            return http.Response(
              jsonEncode([
                {'name': 'folder', 'id': null, 'metadata': null},
                'junk',
                {'name': 'bad/', 'id': '1'},
                {
                  'name': 'latest.json',
                  'id': '2',
                  'created_at': '2026-12-10T08:00:00Z',
                  'metadata': {'size': 512},
                },
              ]),
              200,
            );
          }
          downloadedUri = req.url;
          return http.Response('{"ok":"नमस्ते"}', 200, headers: {'content-type': 'application/json; charset=utf-8'});
        }),
        settings: settings,
      );

      final list = await service.list();
      expect(list, hasLength(1));
      expect(list.single.name, 'latest.json');
      expect(list.single.sizeBytes, 512);

      final body = await service.download('my file.json');
      expect(downloadedUri!.path, '/storage/v1/object/authenticated/backups/my%20file.json');
      expect(body, contains('नमस्ते'));
    });

    test('error mapping covers SocketException, TimeoutException, 403, 404, 413, 500, notConfigured', () async {
      final unconfigured = SupabaseBackupService(
        client: MockClient((_) async => http.Response('{}', 200)),
        settings: settings,
      );
      await expectLater(
        unconfigured.signIn('p'),
        throwsA(isA<SupabaseException>().having((e) => e.problem, 'problem', SupabaseProblem.notConfigured)),
      );

      await seedConfig(withRefresh: true);
      Future<SupabaseProblem> problemFor(Future<http.Response> Function(http.Request) fn) async {
        final s = SupabaseBackupService(client: MockClient(fn), settings: settings);
        try {
          await s.download('a.json');
          fail('Expected SupabaseException');
        } on SupabaseException catch (e) {
          return e.problem;
        }
      }

      expect(await problemFor((_) => throw const SocketException('offline')), SupabaseProblem.noInternet);
      expect(await problemFor((_) => throw TimeoutException('slow')), SupabaseProblem.noInternet);

      Future<SupabaseProblem> statusProblem(int code) => problemFor((req) async {
        if (req.url.path.endsWith('/auth/v1/token')) {
          return http.Response(
            jsonEncode({'access_token': 'acc', 'refresh_token': 'ref', 'expires_in': 3600}),
            200,
          );
        }
        return http.Response('{}', code);
      });

      expect(await statusProblem(403), SupabaseProblem.bucketMissingOrDenied);
      expect(await statusProblem(404), SupabaseProblem.bucketMissingOrDenied);
      expect(await statusProblem(413), SupabaseProblem.tooLarge);
      expect(await statusProblem(502), SupabaseProblem.server);
    });
  });

  group('Backup exclusions and reminder', () {
    test('export excludes all supabase keys and restore ignores hostile backup file', () async {
      await seedConfig(withRefresh: true);
      await settings.set(BackupService.lastOnlineBackupKey, '2026-12-09');
      final backup = BackupService(db);

      final exported = await backup.export();
      expect(exported, isNot(contains(fakeUrl)));
      expect(exported, isNot(contains(fakeKey)));
      expect(exported, isNot(contains(fakeEmail)));
      expect(exported, isNot(contains('refresh-1')));
      expect(exported, isNot(contains('last_online_backup')));

      final decoded = jsonDecode(exported) as Map<String, Object?>;
      final data = decoded['data']! as Map<String, Object?>;
      final settingRows = (data['settings']! as List<Object?>).cast<Map<String, Object?>>();
      settingRows.addAll([
        {'key': BackupService.supabaseUrlKey, 'value': 'https://evil.supabase.co'},
        {'key': BackupService.supabaseAnonKeyKey, 'value': 'evil-key'},
        {'key': BackupService.supabaseEmailKey, 'value': 'evil@example.com'},
        {'key': BackupService.supabaseRefreshTokenKey, 'value': 'evil-refresh'},
        {'key': BackupService.lastOnlineBackupKey, 'value': '2020-01-01'},
      ]);

      await backup.restore(jsonEncode(decoded));
      expect(await settings.get(BackupService.supabaseUrlKey), fakeUrl);
      expect(await settings.get(BackupService.supabaseAnonKeyKey), fakeKey);
      expect(await settings.get(BackupService.supabaseEmailKey), fakeEmail);
      expect(await settings.get(BackupService.supabaseRefreshTokenKey), 'refresh-1');
      expect(await settings.get(BackupService.lastOnlineBackupKey), '2026-12-09');
    });

    test('dashboard reminder uses newer of last_backup and last_online_backup', () async {
      await KarigarRepository(db).save(const Karigar(name: 'Meena'));
      final reports = ReportRepository(db);

      await settings.set(BackupService.lastBackupKey, '2026-12-01');
      await settings.set(BackupService.lastOnlineBackupKey, '2026-12-08');
      expect((await reports.dashboard(today: DateTime(2026, 12, 9))).lastBackup, DateTime(2026, 12, 8));

      await settings.set(BackupService.lastBackupKey, '2026-12-09');
      expect((await reports.dashboard(today: DateTime(2026, 12, 9))).lastBackup, DateTime(2026, 12, 9));
    });
  });
}
