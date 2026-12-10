import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purse_manager/core/dates.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/backup_files.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/bill_repository.dart';
import 'package:purse_manager/data/helper_repository.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/ledger.dart';
import 'package:purse_manager/data/ledger_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt.dart';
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

/// Stands in for the Android share sheet and file picker.
class FakeFiles implements BackupFiles {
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

  late Database db;
  late FakeFiles files;
  late KarigarRepository karigars;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
  }

  Future<void> start(WidgetTester tester, {Future<void> Function()? seed}) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    db = (await tester.runAsync(
      () => AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath),
    ))!;
    files = FakeFiles();
    karigars = KarigarRepository(db);
    if (seed != null) await tester.runAsync(seed);

    final karigarStore = KarigarStore(karigars);
    final lotStore = LotStore(LotRepository(db), ReceiptRepository(db), onChanged: karigarStore.load);
    final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
    final helperRepo = HelperRepository(db);
    final helperStore = HelperStore(helperRepo);
    final backupStore = BackupStore(
      BackupService(db),
      files,
      onRestored: () async {
        await karigarStore.load();
        await helperStore.load();
      },
    );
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
    await settle(tester);
  }

  tearDown(() async => db.close());

  /// Meena has a lot of 50 pieces that was due 3 days ago; 10 came today.
  Future<void> seedLateLot() async {
    final meena = await karigars.save(const Karigar(name: 'Meena'));
    final lots = LotRepository(db);
    final lotId = await lots.create(
      Lot(
        karigarId: meena,
        billNo: '7',
        issueDate: Dates.today().subtract(const Duration(days: 10)),
        dueDate: Dates.today().subtract(const Duration(days: 3)),
        items: [const LotItem(name: 'Clutch', qtyIssued: 50, ratePaise: 10000)],
      ),
    );
    final itemId = (await lots.get(lotId))!.items.single.id!;
    await ReceiptRepository(db).save(
      Receipt(lotId: lotId, date: Dates.today(), lines: [ReceiptLine(lotItemId: itemId, goodQty: 10)]),
    );
  }

  testWidgets('home shows late lots, who is owed, and nags for a first backup', (tester) async {
    await start(tester, seed: seedLateLot);

    expect(find.text('Late lots'), findsOneWidget);
    final due = Dates.display(Dates.today().subtract(const Duration(days: 3)));
    expect(find.text('Bill 7 • due $due • 40 pending'), findsOneWidget);
    // Open lots, pieces pending, received today.
    expect(find.text('Open lots'), findsOneWidget);
    expect(find.text('Received today'), findsOneWidget);
    expect(find.text('Owed to karigars'), findsOneWidget);
    expect(find.text('₹1,000'), findsWidgets);

    expect(find.text('Back up your data'), findsOneWidget);
    expect(find.text('You have not made a backup yet.'), findsOneWidget);
  });

  testWidgets('a fresh shop shows no reminder and no late lots', (tester) async {
    await start(tester);
    expect(find.text('Back up your data'), findsNothing);
    expect(find.text('No late lots. Everything is on time.'), findsOneWidget);
    expect(find.text('Nobody is owed anything.'), findsOneWidget);
  });

  testWidgets('the report adds up the month and lists the karigar', (tester) async {
    await start(tester, seed: seedLateLot);

    await tester.tap(find.byIcon(Icons.bar_chart));
    await settle(tester);

    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Cost of work'), findsOneWidget);
    expect(find.text('10 good • 0 repair • 0 waste'), findsOneWidget);

    // A quiet day has nothing in it.
    await tester.tap(find.text('Last month'));
    await settle(tester);
    // Today may fall in last month only on no day; last month holds no receipts.
    expect(find.text('Nothing happened in these dates.'), findsOneWidget);
  });

  Future<void> openBackup(WidgetTester tester) async {
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Backup and restore'));
    await tester.pumpAndSettle();
  }

  testWidgets('backing up shares the file and remembers the day', (tester) async {
    await start(tester, seed: seedLateLot);
    await openBackup(tester);
    expect(find.text('No backup made yet'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Back up and share'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();

    expect(files.sharedName, BackupService.fileName(Dates.today()));
    expect(files.shared, contains('"Meena"'));
    expect(find.text('Backup file ready'), findsOneWidget);
    expect(find.text('Last backup: ${Dates.display(Dates.today())}'), findsWidgets);
    await settle(tester);
  });

  testWidgets('restore puts the saved data back after a confirmation', (tester) async {
    await start(tester, seed: seedLateLot);
    await openBackup(tester);

    // Back up, then change the data.
    await tester.runAsync(() async {
      await tester.tap(find.text('Back up and share'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle();
    final backup = files.shared!;
    await tester.runAsync(() => karigars.save(const Karigar(name: 'Added later')));

    files.toPick = backup;
    await tester.runAsync(() async {
      await tester.tap(find.text('Choose backup file'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(find.text('Replace all data?'), findsOneWidget);
    expect(find.textContaining('Karigars: 1, helpers: 0, lots: 1, payments: 0'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Replace data'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();

    expect(find.text('Data restored'), findsOneWidget);
    final names = await tester.runAsync(() async => (await karigars.summaries()).map((s) => s.karigar.name).toList());
    expect(names, ['Meena']);
  });

  testWidgets('cancelling the dialog or the picker changes nothing', (tester) async {
    await start(tester, seed: seedLateLot);
    await openBackup(tester);
    await tester.runAsync(() => karigars.save(const Karigar(name: 'Keep me')));

    // Picker cancelled.
    files.toPick = null;
    await tester.runAsync(() async {
      await tester.tap(find.text('Choose backup file'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Replace all data?'), findsNothing);

    // A real backup, but the owner says Cancel.
    final text = await tester.runAsync(() => BackupService(db).export());
    files.toPick = text;
    await tester.runAsync(() async {
      await tester.tap(find.text('Choose backup file'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final names = await tester.runAsync(() async => (await karigars.summaries()).map((s) => s.karigar.name).toList());
    expect(names, containsAll(['Meena', 'Keep me']));
  });

  testWidgets('a wrong file is explained and nothing is replaced', (tester) async {
    await start(tester, seed: seedLateLot);
    await openBackup(tester);

    for (final entry in {
      'this is not json': 'This is not a readable backup file.',
      '{"app":"other"}': 'This file is not a Gayatri Handicraft backup.',
      '{"app":"gayatri-handicraft-backup","format":9,"schema":1,"data":{}}':
          'This backup was made by a newer version of the app. Update the app first.',
    }.entries) {
      files.toPick = entry.key;
      await tester.runAsync(() async {
        await tester.tap(find.text('Choose backup file'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      expect(find.text('Replace all data?'), findsNothing);
    }
    final names = await tester.runAsync(() async => (await karigars.summaries()).map((s) => s.karigar.name).toList());
    expect(names, ['Meena']);
  });

  testWidgets('a payment made today shows in today\'s report', (tester) async {
    await start(
      tester,
      seed: () async {
        final id = await karigars.save(const Karigar(name: 'Asha'));
        await LedgerRepository(db).savePayment(
          Payment(karigarId: id, date: Dates.today(), amountPaise: 250000),
        );
      },
    );
    await tester.tap(find.byIcon(Icons.bar_chart));
    await settle(tester);
    await tester.tap(find.text('Today'));
    await settle(tester);
    expect(find.text('Paid ₹2,500'), findsOneWidget);
  });
}
