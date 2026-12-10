import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/bill_repository.dart';
import 'package:purse_manager/data/backup_files.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/helper_repository.dart';
import 'package:purse_manager/data/report_repository.dart';
import 'package:purse_manager/data/settings_repository.dart';
import 'package:purse_manager/data/supabase_backup_service.dart';
import 'package:purse_manager/state/backup_store.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/ledger_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt.dart';
import 'package:purse_manager/data/receipt_repository.dart';
import 'package:purse_manager/main.dart';
import 'package:purse_manager/state/helper_store.dart';
import 'package:purse_manager/state/karigar_store.dart';
import 'package:purse_manager/state/ledger_store.dart';
import 'package:purse_manager/state/locale_store.dart';
import 'package:purse_manager/state/lot_store.dart';
import 'package:purse_manager/state/online_backup_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Stands in for the Android share sheet and file picker.
class FakeBackupFiles implements BackupFiles {
  String? shared;
  String? sharedName;
  String? saved;
  String? toPick;

  @override
  Future<bool> share(String fileName, String text) async {
    sharedName = fileName;
    shared = text;
    return true;
  }

  @override
  Future<bool> save(String fileName, String text) async {
    saved = text;
    return true;
  }

  @override
  Future<String?> pickText() async => toPick;
}

void main() {
  sqfliteFfiInit();

  testWidgets('add a karigar, give her a lot, see it in her list', (tester) async {
    // A tall screen so the whole lot form is visible without scrolling.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(
      () => AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      ),
    ))!;
    final karigarStore = KarigarStore(KarigarRepository(db));
    final lotStore = LotStore(
      LotRepository(db),
      ReceiptRepository(db),
      onChanged: karigarStore.load,
    );
    final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
    await tester.runAsync(karigarStore.load);

    final helperStore0 = HelperStore(HelperRepository(db));
    await tester.runAsync(helperStore0.load);
    await tester.pumpWidget(
      PurseManagerApp(karigarStore: karigarStore, lotStore: lotStore, ledgerStore: ledgerStore, billRepository: BillRepository(db),
        helperStore: helperStore0,
        helperRepository: HelperRepository(db),
        reportRepository: ReportRepository(db),
        backupStore: BackupStore(BackupService(db), FakeBackupFiles()),
        onlineBackupStore: OnlineBackupStore(
          SupabaseBackupService(
            client: MockClient((_) async => http.Response('{}', 500)),
            settings: SettingsRepository(db),
          ),
          BackupService(db),
        ),
        localeStore: LocaleStore(SettingsRepository(db)),
      ),
    );
    await tester.pumpAndSettle();

    // Home tab shows the overview.
    expect(find.text('Active karigars'), findsOneWidget);

    // Karigars tab is empty at first.
    await tester.tap(find.text('Karigars').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('No karigars yet'), findsOneWidget);

    // Saving the form without a name shows an error.
    await tester.tap(find.text('Add karigar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a name'), findsOneWidget);

    // Fill the form and save.
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Meena');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Village or area'),
      'Unjha',
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(find.text('Meena'), findsOneWidget);
    expect(find.text('Settled'), findsOneWidget);

    // Open her page and start a new lot. Bill number is suggested as 1.
    await tester.tap(find.text('Meena'));
    await tester.pumpAndSettle();
    expect(find.text('No lots yet. Tap New lot when you give raw material.'), findsOneWidget);
    await tester.tap(find.text('New lot'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '1'), findsOneWidget);

    // Missing item details are reported.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Item name'), 'Clutch');
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantity (pieces)'), '50');
    await tester.enterText(find.widgetWithText(TextFormField, 'Rate per piece'), '100');
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();

    // Back on her page: the lot is listed.
    expect(find.text('Bill 1'), findsOneWidget);
    expect(find.text('50 given'), findsOneWidget);
    expect(find.text('50 pending'), findsOneWidget);
    expect(find.text('₹5,000'), findsOneWidget);

    // Open the lot: nothing received yet.
    await tester.tap(find.text('Bill 1'));
    // The lot page shows a spinner while it loads, so settle only after loading.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('Nothing received yet.'), findsOneWidget);

    // Receive 30 good and 5 for repair. Repair needs a reason.
    await tester.tap(find.text('Receive pieces'));
    await tester.pumpAndSettle();
    expect(find.text('Pending now: 50'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Good'), '30');
    await tester.enterText(find.widgetWithText(TextFormField, 'Repair'), '5');
    await tester.pumpAndSettle();
    expect(find.text('This receipt earns ₹3,000'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Write the reason for the repair or waste pieces'), findsOneWidget);

    await tester.tap(find.text('Stitching'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    // Back on the lot: receipt listed, repair pieces still pending.
    expect(find.textContaining('Clutch:  Good 30'), findsOneWidget);
    expect(find.textContaining('(Stitching)'), findsOneWidget);
    expect(find.text('₹3,000'), findsWidgets);
    expect(find.text('20'), findsOneWidget); // pending: 50 - 30

    // Asking for more than is pending is refused.
    await tester.tap(find.text('Receive pieces'));
    await tester.pumpAndSettle();
    expect(find.text('Pending now: 20'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Good'), '21');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Good + repair + waste cannot be more than pending (20)'), findsOneWidget);

    await tester.runAsync(() => db.close());
  });
  testWidgets('pay a karigar, see the advance, penalty and the khata', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(
      () => AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      ),
    ))!;
    final karigarRepo = KarigarRepository(db);
    final lotRepo = LotRepository(db);
    final receiptRepo = ReceiptRepository(db);

    // Meena has already earned Rs 3,000.
    await tester.runAsync(() async {
      final id = await karigarRepo.save(const Karigar(name: 'Meena'));
      final lotId = await lotRepo.create(
        Lot(
          karigarId: id,
          billNo: '1',
          issueDate: DateTime(2026, 12, 1),
          items: const [LotItem(name: 'Clutch', qtyIssued: 50, ratePaise: 10000)],
        ),
      );
      final itemId = (await lotRepo.get(lotId))!.items.single.id!;
      await receiptRepo.save(
        Receipt(
          lotId: lotId,
          date: DateTime(2026, 12, 3),
          lines: [ReceiptLine(lotItemId: itemId, goodQty: 30)],
        ),
      );
    });

    final karigarStore = KarigarStore(karigarRepo);
    final lotStore = LotStore(lotRepo, receiptRepo, onChanged: karigarStore.load);
    final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
    await tester.runAsync(karigarStore.load);

    final helperStore0 = HelperStore(HelperRepository(db));
    await tester.runAsync(helperStore0.load);
    await tester.pumpWidget(
      PurseManagerApp(karigarStore: karigarStore, lotStore: lotStore, ledgerStore: ledgerStore, billRepository: BillRepository(db),
        helperStore: helperStore0,
        helperRepository: HelperRepository(db),
        reportRepository: ReportRepository(db),
        backupStore: BackupStore(BackupService(db), FakeBackupFiles()),
        onlineBackupStore: OnlineBackupStore(
          SupabaseBackupService(
            client: MockClient((_) async => http.Response('{}', 500)),
            settings: SettingsRepository(db),
          ),
          BackupService(db),
        ),
        localeStore: LocaleStore(SettingsRepository(db)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Karigars').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meena'));
    await tester.pumpAndSettle();
    expect(find.text('To pay ₹3,000'), findsOneWidget);

    // An advance: pay Rs 5,000 although only Rs 3,000 is earned.
    await tester.tap(find.text('Add payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '5000');
    await tester.pumpAndSettle();
    expect(find.text('After this an advance of ₹2,000 is outstanding'), findsOneWidget);
    await tester.tap(find.text('UPI'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();
    expect(find.text('Advance ₹2,000'), findsOneWidget);

    // A penalty needs a reason.
    await tester.tap(find.text('Penalty or bonus'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '200');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Write the reason'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Reason'), 'Stain on lining');
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();
    // Penalty lowers what she owes, so the advance grows.
    expect(find.text('Advance ₹2,200'), findsOneWidget);

    // The khata lists everything, newest first, with the balance after each line.
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('Bill 1: 30 good pieces received'), findsOneWidget);
    expect(find.textContaining('Payment • UPI'), findsOneWidget);
    expect(find.text('Penalty'), findsOneWidget);
    expect(find.textContaining('Stain on lining'), findsOneWidget);
    expect(find.text('+₹3,000'), findsOneWidget);
    expect(find.text('−₹5,000'), findsOneWidget);
    expect(find.text('−₹200'), findsNWidgets(2)); // summary and list line
    expect(find.text('Advance ₹2,200'), findsWidgets);

    await tester.runAsync(() => db.close());
  });
  testWidgets('add a helper, enter hours, overtime and an advance', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(
      () => AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      ),
    ))!;
    final karigarStore = KarigarStore(KarigarRepository(db));
    final lotStore = LotStore(LotRepository(db), ReceiptRepository(db), onChanged: karigarStore.load);
    final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
    final helperRepo = HelperRepository(db);
    final helperStore = HelperStore(helperRepo);
    await tester.runAsync(karigarStore.load);
    await tester.runAsync(helperStore.load);

    await tester.pumpWidget(
      PurseManagerApp(
        karigarStore: karigarStore,
        lotStore: lotStore,
        ledgerStore: ledgerStore,
        billRepository: BillRepository(db),
        helperStore: helperStore,
        helperRepository: helperRepo,
        reportRepository: ReportRepository(db),
        backupStore: BackupStore(BackupService(db), FakeBackupFiles()),
        onlineBackupStore: OnlineBackupStore(
          SupabaseBackupService(
            client: MockClient((_) async => http.Response('{}', 500)),
            settings: SettingsRepository(db),
          ),
          BackupService(db),
        ),
        localeStore: LocaleStore(SettingsRepository(db)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Helpers').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('No helpers yet'), findsOneWidget);

    // A rate is needed.
    await tester.tap(find.text('Add helper'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ramesh');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid rate'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Rate per hour'), '60');
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(find.text('Ramesh'), findsOneWidget);
    expect(find.text('₹60 per hour'), findsOneWidget);
    expect(find.text('Settled'), findsOneWidget);

    // Open him and add hours: 8 normal + 2 overtime at the same rate.
    await tester.tap(find.text('Ramesh'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add hours'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter hours worked or overtime'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Hours worked'), '8');
    await tester.enterText(find.widgetWithText(TextFormField, 'Overtime hours'), '2');
    await tester.pumpAndSettle();
    expect(find.text('This day earns ₹600'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.text('To pay ₹600'), findsWidgets); // top chip and history line
    expect(find.text('Worked 8 h + 2 h overtime'), findsOneWidget);

    // An advance bigger than what he earned.
    await tester.tap(find.text('Add payment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '1000');
    await tester.pumpAndSettle();
    expect(find.text('After this an advance of ₹400 is outstanding'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.text('Advance ₹400'), findsWidgets);
    expect(find.text('−₹1,000'), findsOneWidget);
    expect(find.text('+₹600'), findsOneWidget);

    await tester.runAsync(() => db.close());
  });
}
