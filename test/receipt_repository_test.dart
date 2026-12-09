import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt.dart';
import 'package:purse_manager/data/receipt_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late LotRepository lots;
  late ReceiptRepository receipts;
  late KarigarRepository karigars;
  late int meena;
  late int lotId;
  late int clutchId; // 50 pieces at Rs 100
  late int kurtiId; // 20 pieces at Rs 250

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    lots = LotRepository(db);
    receipts = ReceiptRepository(db);
    karigars = KarigarRepository(db);
    meena = await karigars.save(const Karigar(name: 'Meena'));
    lotId = await lots.create(
      Lot(
        karigarId: meena,
        billNo: '1',
        issueDate: DateTime(2026, 12, 1),
        items: const [
          LotItem(name: 'Clutch', variety: 'Red', qtyIssued: 50, ratePaise: 10000),
          LotItem(
            category: ItemCategory.kurti,
            name: 'Kurti',
            qtyIssued: 20,
            ratePaise: 25000,
          ),
        ],
      ),
    );
    final lot = (await lots.get(lotId))!;
    clutchId = lot.items[0].id!;
    kurtiId = lot.items[1].id!;
  });

  tearDown(() async => db.close());

  Receipt receipt({
    int? id,
    DateTime? date,
    List<ReceiptLine>? lines,
    int? forLot,
  }) {
    return Receipt(
      id: id,
      lotId: forLot ?? lotId,
      date: date ?? DateTime(2026, 12, 5),
      lines:
          lines ??
          [ReceiptLine(lotItemId: clutchId, goodQty: 10)],
    );
  }

  test('saves a receipt and reads it back with item names and rates', () async {
    final id = await receipts.save(
      receipt(
        lines: [
          ReceiptLine(
            lotItemId: clutchId,
            goodQty: 30,
            repairQty: 5,
            wasteQty: 2,
            defectReason: ' loose stitching ',
          ),
          ReceiptLine(lotItemId: kurtiId, goodQty: 4),
        ],
      ),
    );

    final saved = (await receipts.get(id))!;
    expect(saved.lotId, lotId);
    expect(saved.date, DateTime(2026, 12, 5));
    expect(saved.lines, hasLength(2));
    final clutch = saved.lines.first;
    expect(clutch.itemTitle, 'Clutch • Red');
    expect(clutch.ratePaise, 10000);
    expect(clutch.goodQty, 30);
    expect(clutch.repairQty, 5);
    expect(clutch.wasteQty, 2);
    expect(clutch.defectReason, 'loose stitching');
    expect(saved.earnedPaise, 30 * 10000 + 4 * 25000);
  });

  test('lines without pieces are dropped, a receipt with none is refused', () async {
    final id = await receipts.save(
      receipt(
        lines: [
          ReceiptLine(lotItemId: clutchId, goodQty: 3),
          ReceiptLine(lotItemId: kurtiId),
        ],
      ),
    );
    expect((await receipts.get(id))!.lines, hasLength(1));

    await expectLater(
      receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId)])),
      throwsA(
        isA<ReceiptException>().having((e) => e.problem, 'problem', ReceiptProblem.noPieces),
      ),
    );
    expect(await receipts.forLot(lotId), hasLength(1));
  });

  test('receipts on different days add up and are listed newest first', () async {
    await receipts.save(receipt(date: DateTime(2026, 12, 3), lines: [ReceiptLine(lotItemId: clutchId, goodQty: 25)]));
    await receipts.save(receipt(date: DateTime(2026, 12, 6), lines: [ReceiptLine(lotItemId: clutchId, goodQty: 10)]));

    final list = await receipts.forLot(lotId);
    expect(list.map((r) => r.date), [DateTime(2026, 12, 6), DateTime(2026, 12, 3)]);

    final item = (await lots.get(lotId))!.items.first;
    expect(item.goodQty, 35);
    expect(item.pendingQty, 15);
    expect(item.earnedPaise, 35 * 10000);
  });

  test('good and waste reduce pending, repair does not', () async {
    await receipts.save(
      receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 30, repairQty: 5, wasteQty: 2)]),
    );
    final lot = (await lots.get(lotId))!;
    expect(lot.items.first.pendingQty, 50 - 30 - 2);
    expect(lot.items.first.repairQty, 5);
    expect(lot.pending, (50 - 32) + 20);
  });

  test('repaired pieces come back later as good pieces', () async {
    await receipts.save(
      receipt(
        date: DateTime(2026, 12, 3),
        lines: [ReceiptLine(lotItemId: clutchId, goodQty: 45, repairQty: 5, defectReason: 'stitch')],
      ),
    );
    // Pending is 5 (the repair pieces). They return fixed:
    await receipts.save(
      receipt(
        date: DateTime(2026, 12, 8),
        lines: [ReceiptLine(lotItemId: clutchId, goodQty: 5)],
      ),
    );
    final item = (await lots.get(lotId))!.items.first;
    expect(item.goodQty, 50);
    expect(item.pendingQty, 0);
    expect(item.earnedPaise, 50 * 10000);
  });

  test('more good + waste than were given is refused', () async {
    await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 45)]));
    await expectLater(
      receipts.save(
        receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 4, wasteQty: 2)]),
      ),
      throwsA(
        isA<ReceiptException>().having(
          (e) => e.problem,
          'problem',
          ReceiptProblem.moreThanIssued,
        ),
      ),
    );
    expect((await lots.get(lotId))!.items.first.goodQty, 45);
  });

  test('exactly the pending amount is accepted', () async {
    await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 45)]));
    await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 3, wasteQty: 2)]));
    expect((await lots.get(lotId))!.items.first.pendingQty, 0);
  });

  test('an item of another lot is refused', () async {
    final otherLot = await lots.create(
      Lot(
        karigarId: meena,
        billNo: '2',
        issueDate: DateTime(2026, 12, 2),
        items: const [LotItem(name: 'Pouch', qtyIssued: 5, ratePaise: 5000)],
      ),
    );
    final pouchId = (await lots.get(otherLot))!.items.single.id!;
    await expectLater(
      receipts.save(receipt(lines: [ReceiptLine(lotItemId: pouchId, goodQty: 1)])),
      throwsA(
        isA<ReceiptException>().having((e) => e.problem, 'problem', ReceiptProblem.wrongLot),
      ),
    );
  });

  group('editing', () {
    test('replaces the old lines instead of adding to them', () async {
      final id = await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 30)]));
      await receipts.save(
        receipt(
          id: id,
          date: DateTime(2026, 12, 7),
          lines: [ReceiptLine(lotItemId: clutchId, goodQty: 20), ReceiptLine(lotItemId: kurtiId, goodQty: 2)],
        ),
      );
      final list = await receipts.forLot(lotId);
      expect(list, hasLength(1));
      expect(list.single.date, DateTime(2026, 12, 7));
      expect(list.single.lines, hasLength(2));
      expect((await lots.get(lotId))!.items.first.goodQty, 20);
    });

    test('can raise a receipt up to the full amount without double counting', () async {
      final id = await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 30)]));
      await receipts.save(receipt(id: id, lines: [ReceiptLine(lotItemId: clutchId, goodQty: 50)]));
      expect((await lots.get(lotId))!.items.first.pendingQty, 0);
    });

    test('a refused edit changes nothing', () async {
      final id = await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 30)]));
      await expectLater(
        receipts.save(receipt(id: id, lines: [ReceiptLine(lotItemId: clutchId, goodQty: 51)])),
        throwsA(isA<ReceiptException>()),
      );
      final unchanged = (await receipts.get(id))!;
      expect(unchanged.lines.single.goodQty, 30);
    });
  });

  test('deleting a receipt makes the pieces pending again', () async {
    final id = await receipts.save(receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 30)]));
    await receipts.delete(id);
    expect(await receipts.get(id), isNull);
    expect(await db.query('receipt_lines'), isEmpty);
    expect((await lots.get(lotId))!.items.first.pendingQty, 50);
  });

  test('earnings flow into the karigar balance', () async {
    await receipts.save(
      receipt(lines: [ReceiptLine(lotItemId: clutchId, goodQty: 40, wasteQty: 2), ReceiptLine(lotItemId: kurtiId, goodQty: 4)]),
    );
    final summary = (await karigars.summary(meena))!;
    expect(summary.earnedPaise, 40 * 10000 + 4 * 25000);
    expect(summary.balancePaise, 40 * 10000 + 4 * 25000);

    final lotSummary = (await lots.forKarigar(meena)).single;
    expect(lotSummary.good, 44);
    expect(lotSummary.waste, 2);
    expect(lotSummary.pending, 70 - 44 - 2);
  });
}
