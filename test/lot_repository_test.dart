import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late LotRepository repo;
  late int meena;
  late int asha;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = LotRepository(db);
    final karigars = KarigarRepository(db);
    meena = await karigars.save(const Karigar(name: 'Meena'));
    asha = await karigars.save(const Karigar(name: 'Asha'));
  });

  tearDown(() async => db.close());

  Lot lotWith(
    int karigarId, {
    String billNo = '1',
    DateTime? due,
    List<LotItem>? items,
  }) {
    return Lot(
      karigarId: karigarId,
      billNo: billNo,
      issueDate: DateTime(2026, 12, 1),
      dueDate: due,
      rawMaterialPaise: 250000,
      notes: 'red lining',
      items:
          items ??
          const [
            LotItem(name: 'Clutch', variety: 'Red', size: 'S', qtyIssued: 50, ratePaise: 10000),
            LotItem(
              category: ItemCategory.kurti,
              name: 'Cotton kurti',
              qtyIssued: 20,
              ratePaise: 25000,
            ),
          ],
    );
  }

  Future<void> receive(int lotItemId, {int good = 0, int repair = 0, int waste = 0}) async {
    final lotId = (await db.query('lot_items', where: 'id = ?', whereArgs: [lotItemId]))
        .first['lot_id'] as int;
    final receiptId = await db.insert('receipts', {
      'lot_id': lotId,
      'receipt_date': '2026-12-05',
      'created_at': 0,
    });
    await db.insert('receipt_lines', {
      'receipt_id': receiptId,
      'lot_item_id': lotItemId,
      'good_qty': good,
      'repair_qty': repair,
      'waste_qty': waste,
    });
  }

  group('bill numbers', () {
    test('first lot of a karigar suggests 1', () async {
      expect(await repo.nextBillNo(meena), '1');
    });

    test('suggests highest numeric number + 1, per karigar', () async {
      await repo.create(lotWith(meena, billNo: '1'));
      await repo.create(lotWith(meena, billNo: '5'));
      await repo.create(lotWith(meena, billNo: 'old-3')); // not numeric: ignored
      expect(await repo.nextBillNo(meena), '6');
      expect(await repo.nextBillNo(asha), '1');
    });

    test('billNoExists is per karigar and can exclude the lot being edited', () async {
      final id = await repo.create(lotWith(meena, billNo: '7'));
      expect(await repo.billNoExists(meena, '7'), isTrue);
      expect(await repo.billNoExists(meena, ' 7 '), isTrue);
      expect(await repo.billNoExists(asha, '7'), isFalse);
      expect(await repo.billNoExists(meena, '7', excludeLotId: id), isFalse);
    });
  });

  group('create and read', () {
    test('lot comes back with all its items and details', () async {
      final id = await repo.create(lotWith(meena, due: DateTime(2026, 12, 10)));
      final lot = (await repo.get(id))!;
      expect(lot.billNo, '1');
      expect(lot.issueDate, DateTime(2026, 12, 1));
      expect(lot.dueDate, DateTime(2026, 12, 10));
      expect(lot.rawMaterialPaise, 250000);
      expect(lot.notes, 'red lining');
      expect(lot.items, hasLength(2));
      expect(lot.items.first.variety, 'Red');
      expect(lot.items.last.category, ItemCategory.kurti);
      expect(lot.issued, 70);
      expect(lot.orderValuePaise, 50 * 10000 + 20 * 25000);
      expect(lot.pending, 70);
    });

    test('list is newest first with totals', () async {
      await repo.create(lotWith(meena, billNo: '1'));
      final second = await repo.create(
        Lot(
          karigarId: meena,
          billNo: '2',
          issueDate: DateTime(2026, 12, 3),
          items: const [LotItem(name: 'Pouch', qtyIssued: 10, ratePaise: 5000)],
        ),
      );
      final list = await repo.forKarigar(meena);
      expect(list.map((s) => s.lot.billNo), ['2', '1']);
      expect(list.first.lot.id, second);
      expect(list.first.issued, 10);
      expect(list.first.pending, 10);
      expect(list.last.issued, 70);
      expect(await repo.forKarigar(asha), isEmpty);
    });
  });

  group('pending, done and late', () {
    test('only good and waste reduce pending; repair stays pending', () async {
      final id = await repo.create(lotWith(meena));
      final item = (await repo.get(id))!.items.first;
      await receive(item.id!, good: 30, repair: 5, waste: 2);

      final lot = (await repo.get(id))!;
      final clutch = lot.items.first;
      expect(clutch.goodQty, 30);
      expect(clutch.repairQty, 5);
      expect(clutch.wasteQty, 2);
      expect(clutch.pendingQty, 50 - 30 - 2);
      expect(clutch.earnedPaise, 30 * 10000);

      final summary = (await repo.forKarigar(meena)).single;
      expect(summary.pending, 70 - 32);
      expect(summary.earnedPaise, 30 * 10000);
      expect(summary.isDone, isFalse);
    });

    test('lot is done when nothing is pending', () async {
      final id = await repo.create(
        lotWith(
          meena,
          items: const [LotItem(name: 'Clutch', qtyIssued: 10, ratePaise: 10000)],
        ),
      );
      final item = (await repo.get(id))!.items.single;
      await receive(item.id!, good: 8, waste: 2);
      expect((await repo.forKarigar(meena)).single.isDone, isTrue);
      expect((await repo.get(id))!.isDone, isTrue);
    });

    test('late means past due date with pieces pending', () async {
      final id = await repo.create(lotWith(meena, due: DateTime(2026, 12, 10)));
      final lot = (await repo.get(id))!;
      expect(lot.isLate(DateTime(2026, 12, 10)), isFalse); // due today
      expect(lot.isLate(DateTime(2026, 12, 11)), isTrue);

      // Everything received: no longer late.
      for (final item in lot.items) {
        await receive(item.id!, good: item.qtyIssued);
      }
      expect((await repo.get(id))!.isLate(DateTime(2026, 12, 20)), isFalse);
    });

    test('a lot without due date is never late', () async {
      final id = await repo.create(lotWith(meena));
      expect((await repo.get(id))!.isLate(DateTime(2030, 1, 1)), isFalse);
    });
  });

  group('update', () {
    test('changes details, edits and adds items, removes items', () async {
      final id = await repo.create(lotWith(meena));
      final original = (await repo.get(id))!;
      final clutch = original.items.first;

      await repo.update(
        Lot(
          id: id,
          karigarId: meena,
          billNo: '9',
          issueDate: DateTime(2026, 12, 2),
          items: [
            LotItem(
              id: clutch.id,
              name: 'Clutch',
              variety: 'Blue',
              qtyIssued: 60,
              ratePaise: 12000,
            ),
            const LotItem(name: 'Wallet', qtyIssued: 5, ratePaise: 30000),
          ],
        ),
      );

      final updated = (await repo.get(id))!;
      expect(updated.billNo, '9');
      expect(updated.issueDate, DateTime(2026, 12, 2));
      expect(updated.items, hasLength(2)); // kurti removed, wallet added
      expect(updated.items.first.id, clutch.id);
      expect(updated.items.first.variety, 'Blue');
      expect(updated.items.first.qtyIssued, 60);
      expect(updated.items.first.ratePaise, 12000);
      expect(updated.items.last.name, 'Wallet');
    });

    test('an item with received pieces cannot be removed', () async {
      final id = await repo.create(lotWith(meena));
      final lot = (await repo.get(id))!;
      await receive(lot.items.first.id!, good: 10);

      await expectLater(
        repo.update(
          Lot(
            id: id,
            karigarId: meena,
            billNo: '1',
            issueDate: DateTime(2026, 12, 1),
            items: [lot.items.last], // drops the clutch line
          ),
        ),
        throwsA(
          isA<LotEditException>().having(
            (e) => e.problem,
            'problem',
            LotEditProblem.removedItemHasReceipts,
          ),
        ),
      );
      // Nothing was changed.
      expect((await repo.get(id))!.items, hasLength(2));
    });

    test('quantity cannot go below what was already received', () async {
      final id = await repo.create(lotWith(meena));
      final lot = (await repo.get(id))!;
      final clutch = lot.items.first;
      await receive(clutch.id!, good: 30, waste: 5);

      Lot withQty(int qty) => Lot(
        id: id,
        karigarId: meena,
        billNo: '1',
        issueDate: DateTime(2026, 12, 1),
        items: [
          LotItem(id: clutch.id, name: 'Clutch', qtyIssued: qty, ratePaise: 10000),
          lot.items.last,
        ],
      );

      await expectLater(
        repo.update(withQty(34)),
        throwsA(
          isA<LotEditException>().having(
            (e) => e.problem,
            'problem',
            LotEditProblem.qtyBelowReceived,
          ),
        ),
      );
      await repo.update(withQty(35)); // exactly what was received is fine
      expect((await repo.get(id))!.items.first.qtyIssued, 35);
    });
  });

  group('delete', () {
    test('removes the lot, its items and receipts, keeps the payment', () async {
      final id = await repo.create(lotWith(meena));
      final item = (await repo.get(id))!.items.first;
      await receive(item.id!, good: 10);
      await db.insert('payments', {
        'karigar_id': meena,
        'lot_id': id,
        'pay_date': '2026-12-06',
        'amount_paise': 10000,
        'created_at': 0,
      });

      await repo.delete(id);

      expect(await repo.get(id), isNull);
      expect(await db.query('lot_items'), isEmpty);
      expect(await db.query('receipts'), isEmpty);
      expect(await db.query('receipt_lines'), isEmpty);
      final payment = (await db.query('payments')).single;
      expect(payment['lot_id'], isNull);
    });
  });

  group('suggestions', () {
    test('item names: distinct, most recent first, ignoring case', () async {
      await repo.create(
        lotWith(
          meena,
          items: const [LotItem(name: 'Clutch', qtyIssued: 1, ratePaise: 100)],
        ),
      );
      await repo.create(
        lotWith(
          meena,
          billNo: '2',
          items: const [
            LotItem(name: 'Pouch', qtyIssued: 1, ratePaise: 100),
            LotItem(name: 'clutch', qtyIssued: 1, ratePaise: 100),
          ],
        ),
      );
      final names = await repo.itemNames();
      expect(names.map((n) => n.toLowerCase()), ['clutch', 'pouch']);
    });

    test('last rate is the most recently used one for that name', () async {
      await repo.create(
        lotWith(
          meena,
          items: const [LotItem(name: 'Clutch', qtyIssued: 1, ratePaise: 10000)],
        ),
      );
      await repo.create(
        lotWith(
          asha,
          items: const [LotItem(name: 'clutch', qtyIssued: 1, ratePaise: 12500)],
        ),
      );
      expect(await repo.lastRatePaise('CLUTCH'), 12500);
      expect(await repo.lastRatePaise('Unknown'), isNull);
    });
  });
}
