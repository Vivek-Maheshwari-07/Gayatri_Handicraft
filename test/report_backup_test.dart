import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/helper.dart';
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
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KarigarRepository karigars;
  late LotRepository lots;
  late ReceiptRepository receipts;
  late LedgerRepository ledger;
  late HelperRepository helpers;
  late ReportRepository reports;
  late BackupService backup;
  late int meena;
  late int asha;
  late int ramesh;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    karigars = KarigarRepository(db);
    lots = LotRepository(db);
    receipts = ReceiptRepository(db);
    ledger = LedgerRepository(db);
    helpers = HelperRepository(db);
    reports = ReportRepository(db);
    backup = BackupService(db);
    meena = await karigars.save(const Karigar(name: 'Meena'));
    asha = await karigars.save(const Karigar(name: 'Asha'));
    ramesh = await helpers.save(const Helper(name: 'Ramesh', ratePerHourPaise: 6000));
  });

  tearDown(() async => db.close());

  /// A second, separate database (the plain in-memory path is shared).
  Future<Database> openFresh() => databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      singleInstance: false,
      version: AppDatabase.version,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, _) async {
        for (final statement in AppDatabase.schemaV1) {
          await d.execute(statement);
        }
      },
    ),
  );

  Future<(int, int)> giveLot(int karigarId, String billNo, {int qty = 50, DateTime? due}) async {
    final lotId = await lots.create(
      Lot(
        karigarId: karigarId,
        billNo: billNo,
        issueDate: DateTime(2026, 11, 20),
        dueDate: due,
        items: [LotItem(name: 'Clutch', qtyIssued: qty, ratePaise: 10000)],
      ),
    );
    return (lotId, (await lots.get(lotId))!.items.single.id!);
  }

  Future<void> receive(int lotId, int itemId, DateTime date, {int good = 0, int repair = 0, int waste = 0}) {
    return receipts.save(
      Receipt(
        lotId: lotId,
        date: date,
        lines: [ReceiptLine(lotItemId: itemId, goodQty: good, repairQty: repair, wasteQty: waste)],
      ),
    );
  }

  group('dashboard', () {
    test('an empty shop has nothing to show', () async {
      final other = await openFresh();
      final d = await ReportRepository(other).dashboard(today: DateTime(2026, 12, 9));
      await other.close();
      expect(d.openLots, 0);
      expect(d.lateCount, 0);
      expect(d.hasData, isFalse);
      expect(d.lastBackup, isNull);
    });

    test('counts open and late lots; finished and undated lots are not late', () async {
      final today = DateTime(2026, 12, 9);
      // Late: due 1 Dec, 50 issued, 20 good + 5 waste => 25 pending.
      final (late, lateItem) = await giveLot(meena, '1', due: DateTime(2026, 12, 1));
      await receive(late, lateItem, DateTime(2026, 12, 3), good: 20, waste: 5);
      // Late but a repair piece does not count as done.
      final (late2, late2Item) = await giveLot(asha, '1', qty: 10, due: DateTime(2026, 11, 25));
      await receive(late2, late2Item, DateTime(2026, 12, 3), good: 4, repair: 6);
      // Open but not yet due.
      await giveLot(meena, '2', qty: 30, due: DateTime(2026, 12, 20));
      // Open, no due date.
      await giveLot(asha, '2', qty: 7);
      // Finished, even though overdue.
      final (done, doneItem) = await giveLot(asha, '3', qty: 5, due: DateTime(2026, 11, 22));
      await receive(done, doneItem, DateTime(2026, 12, 2), good: 5);

      final d = await reports.dashboard(today: today);
      expect(d.openLots, 4);
      expect(d.pendingPieces, 25 + 6 + 30 + 7);
      expect(d.lateCount, 2);
      // Most overdue first.
      expect(d.lateLots.map((l) => '${l.karigarName} #${l.billNo}'), ['Asha #1', 'Meena #1']);
      expect(d.lateLots.first.pending, 6);
      expect(d.hasData, isTrue);
    });

    test('a lot due today is not late yet; the list is capped', () async {
      await giveLot(meena, '1', due: DateTime(2026, 12, 9));
      expect((await reports.dashboard(today: DateTime(2026, 12, 9))).lateCount, 0);
      expect((await reports.dashboard(today: DateTime(2026, 12, 10))).lateCount, 1);

      for (var i = 2; i <= 8; i++) {
        await giveLot(meena, '$i', due: DateTime(2026, 12, 1));
      }
      final d = await reports.dashboard(today: DateTime(2026, 12, 10), lateLimit: 3);
      expect(d.lateCount, 8);
      expect(d.lateLots, hasLength(3));
    });

    test('pieces received today and the last backup day', () async {
      final (lot, item) = await giveLot(meena, '1');
      await receive(lot, item, DateTime(2026, 12, 9), good: 3, repair: 2, waste: 1);
      await receive(lot, item, DateTime(2026, 12, 8), good: 9);
      await backup.markBackedUp(DateTime(2026, 12, 7));
      final d = await reports.dashboard(today: DateTime(2026, 12, 9));
      expect(d.receivedToday, 6);
      expect(d.lastBackup, DateTime(2026, 12, 7));
    });
  });

  group('period report', () {
    test('adds up karigars and helpers inside the range only', () async {
      final (lot, item) = await giveLot(meena, '1');
      await receive(lot, item, DateTime(2026, 12, 1), good: 10, repair: 2); // out of range
      await receive(lot, item, DateTime(2026, 12, 5), good: 20, repair: 3, waste: 1);
      await receive(lot, item, DateTime(2026, 12, 7), good: 5);
      await ledger.savePayment(
        Payment(karigarId: meena, date: DateTime(2026, 12, 6), amountPaise: 150000),
      );
      await ledger.savePayment(
        Payment(karigarId: meena, date: DateTime(2026, 12, 20), amountPaise: 99999), // out
      );
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          date: DateTime(2026, 12, 6),
          kind: AdjustmentKind.penalty,
          amountPaise: 20000,
          reason: 'late',
        ),
      );
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          date: DateTime(2026, 12, 7),
          kind: AdjustmentKind.bonus,
          amountPaise: 5000,
          reason: 'neat',
        ),
      );
      await helpers.saveDay(
        HelperDay(helperId: ramesh, date: DateTime(2026, 12, 5), hours: 8, overtimeHours: 2, ratePaise: 6000),
      );
      await helpers.saveDay(
        HelperDay(helperId: ramesh, date: DateTime(2026, 12, 6), hours: 7.5, ratePaise: 6000),
      );
      await helpers.saveDay(
        HelperDay(helperId: ramesh, date: DateTime(2026, 11, 30), hours: 8, ratePaise: 6000), // out
      );
      await helpers.savePayment(
        HelperPayment(helperId: ramesh, date: DateTime(2026, 12, 7), amountPaise: 50000),
      );

      final r = await reports.period(DateTime(2026, 12, 5), DateTime(2026, 12, 7));

      expect(r.karigars, hasLength(1));
      final m = r.karigars.single;
      expect(m.name, 'Meena');
      expect([m.goodQty, m.repairQty, m.wasteQty], [25, 3, 1]);
      expect(m.earnedPaise, 250000);
      expect(m.adjustmentPaise, -15000);
      expect(m.paidPaise, 150000);
      expect(m.workPaise, 235000);

      expect(r.helpers, hasLength(1));
      final h = r.helpers.single;
      expect(h.minutes, 10 * 60 + 450);
      expect(h.hours, 17.5);
      expect(h.earnedPaise, 60000 + 45000);
      expect(h.paidPaise, 50000);

      expect(r.goodQty, 25);
      expect(r.workCostPaise, 235000 + 105000);
      expect(r.paidPaise, 150000 + 50000);
      expect(r.isEmpty, isFalse);
    });

    test('both end days are included and a quiet period is empty', () async {
      final (lot, item) = await giveLot(meena, '1');
      await receive(lot, item, DateTime(2026, 12, 5), good: 1);
      await receive(lot, item, DateTime(2026, 12, 7), good: 1);
      final r = await reports.period(DateTime(2026, 12, 5), DateTime(2026, 12, 7));
      expect(r.goodQty, 2);

      final quiet = await reports.period(DateTime(2027, 1, 1), DateTime(2027, 1, 7));
      expect(quiet.isEmpty, isTrue);
      expect(quiet.workCostPaise, 0);
    });

    test('people with only a payment still show up, sorted by name', () async {
      await ledger.savePayment(
        Payment(karigarId: meena, date: DateTime(2026, 12, 5), amountPaise: 1000),
      );
      await ledger.savePayment(
        Payment(karigarId: asha, date: DateTime(2026, 12, 5), amountPaise: 2000),
      );
      final r = await reports.period(DateTime(2026, 12, 5), DateTime(2026, 12, 5));
      expect(r.karigars.map((k) => k.name), ['Asha', 'Meena']);
      expect(r.karigars.first.goodQty, 0);
      expect(r.karigarPaidPaise, 3000);
    });
  });

  group('backup', () {
    Future<void> fill() async {
      final (lot, item) = await giveLot(meena, '1', due: DateTime(2026, 12, 1));
      await receive(lot, item, DateTime(2026, 12, 5), good: 20, repair: 3, waste: 1);
      await ledger.savePayment(
        Payment(karigarId: meena, lotId: lot, date: DateTime(2026, 12, 6), amountPaise: 150000),
      );
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: asha,
          date: DateTime(2026, 12, 6),
          kind: AdjustmentKind.bonus,
          amountPaise: 5000,
          reason: 'neat',
        ),
      );
      await helpers.saveDay(
        HelperDay(helperId: ramesh, date: DateTime(2026, 12, 5), hours: 7.5, overtimeHours: 1, ratePaise: 6000),
      );
      await helpers.savePayment(
        HelperPayment(helperId: ramesh, date: DateTime(2026, 12, 7), amountPaise: 50000, mode: PaymentMode.upi),
      );
    }

    Future<Map<String, Object?>> snapshot() async {
      final out = <String, Object?>{};
      for (final t in BackupService.tables) {
        out[t] = await db.query(t, orderBy: t == 'settings' ? 'key' : 'id');
      }
      return out;
    }

    test('file name carries the day', () {
      expect(BackupService.fileName(DateTime(2026, 12, 9)), 'Gayatri-Handicraft-backup-2026-12-09.json');
    });

    test('inspect tells what is inside', () async {
      await fill();
      final s = backup.inspect(await backup.export(now: DateTime(2026, 12, 9, 18, 30)));
      expect(s.karigars, 2);
      expect(s.helpers, 1);
      expect(s.lots, 1);
      expect(s.payments, 1);
      expect(s.createdAt, DateTime(2026, 12, 9, 18, 30));
    });

    test('restoring into an empty database gives back exactly the same data', () async {
      await fill();
      final before = await snapshot();
      final json = await backup.export();

      final fresh = await openFresh();
      expect(await fresh.query('karigars'), isEmpty);
      await BackupService(fresh).restore(json);
      for (final t in BackupService.tables) {
        expect(
          await fresh.query(t, orderBy: t == 'settings' ? 'key' : 'id'),
          before[t],
          reason: t,
        );
      }
      // The numbers still add up in the restored copy.
      final restored = await KarigarRepository(fresh).summaries();
      final m = restored.firstWhere((s) => s.karigar.name == 'Meena');
      expect(m.earnedPaise, 200000);
      expect(m.paidPaise, 150000);
      expect((await HelperRepository(fresh).summaries()).single.earnedPaise, 51000);
      await fresh.close();
    });

    test('restore replaces what is there now, and new rows get fresh ids', () async {
      await fill();
      final json = await backup.export();

      // Changes made after the backup.
      await karigars.save(const Karigar(name: 'Later'));
      final (lot2, item2) = await giveLot(asha, '9');
      await receive(lot2, item2, DateTime(2026, 12, 8), good: 1);

      await backup.restore(json);
      final names = (await karigars.summaries()).map((s) => s.karigar.name).toList()..sort();
      expect(names, ['Asha', 'Meena']);
      expect(await db.query('lots'), hasLength(1));
      expect(await db.query('receipts'), hasLength(1));

      final id = await karigars.save(const Karigar(name: 'New'));
      expect(id, greaterThan(2));
    });

    test('shop details travel with the backup, the last-backup day does not', () async {
      await db.insert('settings', {'key': 'shop_address', 'value': 'Main Road, Unjha'},
          conflictAlgorithm: ConflictAlgorithm.replace);
      await backup.markBackedUp(DateTime(2026, 12, 1));
      final json = await backup.export();
      expect(json.contains('last_backup'), isFalse);

      await db.insert('settings', {'key': 'shop_address', 'value': 'Changed'},
          conflictAlgorithm: ConflictAlgorithm.replace);
      await backup.markBackedUp(DateTime(2026, 12, 9));
      await backup.restore(json);

      final rows = await db.query('settings', where: 'key = ?', whereArgs: ['shop_address']);
      expect(rows.single['value'], 'Main Road, Unjha');
      expect(await backup.lastBackup(), DateTime(2026, 12, 9));
    });

    test('a bad file is refused and leaves the data alone', () async {
      await fill();
      final before = await snapshot();
      final good = jsonDecode(await backup.export()) as Map<String, Object?>;

      BackupProblem? problem(String text) {
        try {
          backup.inspect(text);
          return null;
        } on BackupException catch (e) {
          return e.reason;
        }
      }

      expect(problem('not json at all'), BackupProblem.unreadable);
      expect(problem('[1,2]'), BackupProblem.unreadable);
      expect(problem('{"app":"something-else"}'), BackupProblem.notOurs);
      expect(problem(jsonEncode({...good, 'format': 99})), BackupProblem.tooNew);
      expect(problem(jsonEncode({...good, 'schema': 99})), BackupProblem.tooNew);
      expect(problem(jsonEncode({...good, 'data': <String, Object?>{}})), BackupProblem.unreadable);
      expect(problem(jsonEncode({...good, 'format': 'one'})), BackupProblem.unreadable);

      // A column name that tries to be clever.
      final data = Map<String, Object?>.from(good['data']! as Map<String, Object?>);
      data['karigars'] = [
        {'id': 1, 'name': 'x', 'created_at; DROP TABLE lots': 1},
      ];
      expect(problem(jsonEncode({...good, 'data': data})), BackupProblem.unreadable);

      await expectLater(
        backup.restore('garbage'),
        throwsA(isA<BackupException>()),
      );
      expect(await snapshot(), before);
    });

    test('a file that breaks a rule half way rolls everything back', () async {
      await fill();
      final before = await snapshot();
      final good = jsonDecode(await backup.export()) as Map<String, Object?>;
      final data = Map<String, Object?>.from(good['data']! as Map<String, Object?>);
      // Parses fine, but the payment points to a karigar that is not in the file.
      final payments = (data['payments']! as List<Object?>).cast<Map<String, Object?>>();
      data['payments'] = [
        {...payments.first, 'karigar_id': 999},
      ];

      await expectLater(
        backup.restore(jsonEncode({...good, 'data': data})),
        throwsA(anything),
      );
      expect(await snapshot(), before);
    });
  });
}
