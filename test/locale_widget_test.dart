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

  testWidgets('switching language in More updates UI to Gujarati and back to English', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(
      () => AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath),
    ))!;
    addTearDown(() async => db.close());

    final karigarStore = KarigarStore(KarigarRepository(db));
    final lotStore = LotStore(LotRepository(db), ReceiptRepository(db), onChanged: karigarStore.load);
    final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
    final helperRepo = HelperRepository(db);
    final helperStore = HelperStore(helperRepo);
    final backupStore = BackupStore(BackupService(db), _NoopFiles());
    final settingsRepo = SettingsRepository(db);
    final onlineBackupStore = OnlineBackupStore(
      SupabaseBackupService(
        client: MockClient((_) async => http.Response('{}', 500)),
        settings: settingsRepo,
      ),
      BackupService(db),
    );
    final localeStore = LocaleStore(settingsRepo);

    await tester.runAsync(() async {
      await karigarStore.load();
      await helperStore.load();
      await backupStore.load();
      await onlineBackupStore.load();
      await localeStore.load();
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

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ગુજરાતી').last);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(find.text('હોમ'), findsOneWidget);
    expect(find.text('કારીગર'), findsOneWidget);
    expect(find.text('હેલ્પર'), findsOneWidget);
    expect(find.text('ભાષા'), findsOneWidget);
    expect(localeStore.locale.languageCode, 'gu');

    // Switch back to English.
    await tester.tap(find.text('ભાષા'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('English').last);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(localeStore.locale.languageCode, 'en');
  });
}
