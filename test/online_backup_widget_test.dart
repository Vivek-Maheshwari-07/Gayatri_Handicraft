import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purse_manager/core/dates.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/backup_files.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/bill_repository.dart';
import 'package:purse_manager/data/helper_repository.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/ledger_repository.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt_repository.dart';
import 'package:purse_manager/data/report_repository.dart';
import 'package:purse_manager/data/settings_repository.dart';
import 'package:purse_manager/data/supabase_backup_service.dart';
import 'package:purse_manager/main.dart';
import 'package:purse_manager/state/backup_store.dart';
import 'package:purse_manager/state/helper_store.dart';
import 'package:purse_manager/state/karigar_store.dart';
import 'package:purse_manager/state/ledger_store.dart';
import 'package:purse_manager/state/locale_store.dart';
import 'package:purse_manager/state/lot_store.dart';
import 'package:purse_manager/state/online_backup_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _NoopFiles implements BackupFiles {
  @override
  Future<bool> share(String fileName, String text) async => false;

  @override
  Future<bool> save(String fileName, String text) async => false;

  @override
  Future<String?> pickText() async => null;
}

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    await initializeDateFormatting();
  });

  tearDown(() {
    Dates.locale = 'en';
  });

  late Database db;
  late KarigarRepository karigars;
  late LocaleStore localeStore;

  Future<void> start(
    WidgetTester tester, {
    required Future<http.Response> Function(http.Request) handler,
    String lang = 'en',
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    db = (await tester.runAsync(
      () => AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath),
    ))!;
    addTearDown(() async => db.close());

    karigars = KarigarRepository(db);
    await tester.runAsync(() => karigars.save(const Karigar(name: 'Meena')));

    final settingsRepo = SettingsRepository(db);
    final backupService = BackupService(db);
    final karigarStore = KarigarStore(karigars);
    final lotStore = LotStore(LotRepository(db), ReceiptRepository(db), onChanged: karigarStore.load);
    final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
    final helperRepo = HelperRepository(db);
    final helperStore = HelperStore(helperRepo);
    final backupStore = BackupStore(backupService, _NoopFiles());
    final onlineBackupStore = OnlineBackupStore(
      SupabaseBackupService(client: MockClient(handler), settings: settingsRepo),
      backupService,
      onRestored: () async {
        await karigarStore.load();
        await helperStore.load();
      },
    );
    localeStore = LocaleStore(settingsRepo);

    await tester.runAsync(() async {
      await karigarStore.load();
      await helperStore.load();
      await backupStore.load();
      await onlineBackupStore.load();
      await localeStore.setLanguage(lang);
    });

    await tester.pumpWidget(
      PurseManagerApp(
        karigarStore: karigarStore,
        lotStore: lotStore,
        ledgerStore: ledgerStore,
        billRepository: BillRepository(db),
        helperStore: helperStore,
        helperRepository: helperRepo,
        reportRepository: ReportRepository(db),
        backupStore: backupStore,
        onlineBackupStore: onlineBackupStore,
        localeStore: localeStore,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('configure, sign in, back up now, list copies, and restore with confirmation', (tester) async {
    String? storedBackup;
    await start(
      tester,
      handler: (req) async {
        if (req.url.path.endsWith('/auth/v1/token')) {
          return http.Response(
            jsonEncode({'access_token': 'acc-1', 'refresh_token': 'ref-1', 'expires_in': 3600}),
            200,
          );
        }
        if (req.url.path.contains('/object/backups/')) {
          storedBackup = req.body;
          return http.Response('{}', 200);
        }
        if (req.url.path.endsWith('/object/list/backups')) {
          return http.Response(
            jsonEncode(
              storedBackup == null
                  ? []
                  : [
                      {
                        'name': 'latest.json',
                        'id': '1',
                        'created_at': '2026-12-10T10:00:00Z',
                        'metadata': {'size': 2048},
                      },
                    ],
            ),
            200,
          );
        }
        if (req.url.path.contains('/object/authenticated/backups/')) {
          return http.Response(storedBackup ?? '{}', 200);
        }
        return http.Response('{}', 404);
      },
    );

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Online backup'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Project URL'), 'https://example.supabase.co');
    await tester.enterText(find.widgetWithText(TextField, 'Anon / publishable key'), 'fake-anon-key');
    await tester.enterText(find.widgetWithText(TextField, 'E-mail'), 'owner@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'secret');

    await tester.runAsync(() async {
      await tester.tap(find.text('Sign in & test'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.text('Signed in to Supabase'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Back up now'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.text('Online backup saved'), findsOneWidget);
    expect(find.text('latest.json'), findsOneWidget);

    // Add a karigar locally, then restore from online.
    await tester.runAsync(() => karigars.save(const Karigar(name: 'Later')));

    await tester.runAsync(() async {
      await tester.tap(find.text('Restore from online'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.text('Replace all data?'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Replace data'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.text('Data restored'), findsOneWidget);

    final names = await tester.runAsync(() async => (await karigars.summaries()).map((s) => s.karigar.name).toList());
    expect(names, ['Meena']);
  });

  testWidgets('shows wrong password and no-internet messages, and works in Gujarati', (tester) async {
    var offline = false;
    await start(
      tester,
      lang: 'gu',
      handler: (req) async {
        if (offline) throw const SocketException('offline');
        return http.Response('{"error":"invalid_grant"}', 400);
      },
    );

    await tester.tap(find.text('વધુ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ઓનલાઇન બેકઅપ'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'પ્રોજેક્ટ URL'), 'https://example.supabase.co');
    await tester.enterText(find.widgetWithText(TextField, 'Anon / પબ્લિશેબલ કી'), 'fake-anon-key');
    await tester.enterText(find.widgetWithText(TextField, 'ઈ-મેલ'), 'owner@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'પાસવર્ડ'), 'wrong');

    await tester.tap(find.text('સાઇન ઇન અને ટેસ્ટ'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.text('ખોટો ઈ-મેલ અથવા પાસવર્ડ.'), findsOneWidget);

    offline = true;
    await tester.tap(find.text('સાઇન ઇન અને ટેસ્ટ'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.text('ઇન્ટરનેટ નથી અથવા સર્વર મળ્યું નહીં.'), findsOneWidget);
  });
}
