import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/ledger.dart';
import 'package:purse_manager/data/ledger_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt.dart';
import 'package:purse_manager/data/receipt_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late LedgerRepository ledger;
  late KarigarRepository karigars;
  late LotRepository lots;
  late ReceiptRepository receipts;
  late int meena;
  late int asha;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    ledger = LedgerRepository(db);
    karigars = KarigarRepository(db);
    lots = LotRepository(db);
    receipts = ReceiptRepository(db);
    meena = await karigars.save(const Karigar(name: 'Meena'));
    asha = await karigars.save(const Karigar(name: 'Asha'));
  });

  tearDown(() async => db.close());

  /// A lot of [qty] pieces at [ratePaise] for [karigarId]. Returns
  /// (lotId, lotItemId).
  Future<(int, int)> giveLot(
    int karigarId, {
    String billNo = '1',
    int qty = 50,
    int ratePaise = 10000,
  }) async {
    final lotId = await lots.create(
      Lot(
        karigarId: karigarId,
        billNo: billNo,
        issueDate: DateTime(2026, 12, 1),
        items: [LotItem(name: 'Clutch', qtyIssued: qty, ratePaise: ratePaise)],
      ),
    );
    final itemId = (await lots.get(lotId))!.items.single.id!;
    return (lotId, itemId);
  }

  Future<void> receive(int lotId, int itemId, int good, DateTime date) async {
    await receipts.save(
      Receipt(
        lotId: lotId,
        date: date,
        lines: [ReceiptLine(lotItemId: itemId, goodQty: good)],
      ),
    );
  }

  Payment pay(int karigarId, int paise, {DateTime? date, int? lotId, PaymentMode mode = PaymentMode.cash}) {
    return Payment(
      karigarId: karigarId,
      lotId: lotId,
      date: date ?? DateTime(2026, 12, 5),
      amountPaise: paise,
      mode: mode,
    );
  }

  group('payments', () {
    test('save, read back, change and delete', () async {
      final (lotId, _) = await giveLot(meena);
      final id = await ledger.savePayment(
        Payment(
          karigarId: meena,
          lotId: lotId,
          date: DateTime(2026, 12, 5),
          amountPaise: 150050,
          mode: PaymentMode.upi,
          notes: ' first part ',
        ),
      );
      final saved = (await ledger.getPayment(id))!;
      expect(saved.amountPaise, 150050);
      expect(saved.mode, PaymentMode.upi);
      expect(saved.lotId, lotId);
      expect(saved.date, DateTime(2026, 12, 5));
      expect(saved.notes, 'first part');

      await ledger.savePayment(
        Payment(
          id: id,
          karigarId: meena,
          date: DateTime(2026, 12, 6),
          amountPaise: 200000,
        ),
      );
      final changed = (await ledger.getPayment(id))!;
      expect(changed.amountPaise, 200000);
      expect(changed.mode, PaymentMode.cash);
      expect(changed.lotId, isNull);

      await ledger.deletePayment(id);
      expect(await ledger.getPayment(id), isNull);
    });

    test('an amount of zero or less is refused', () async {
      expect(() => ledger.savePayment(pay(meena, 0)), throwsArgumentError);
      expect(() => ledger.savePayment(pay(meena, -100)), throwsArgumentError);
    });
  });

  group('penalty and bonus', () {
    test('save, read back and delete', () async {
      final id = await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          date: DateTime(2026, 12, 6),
          kind: AdjustmentKind.penalty,
          amountPaise: 20000,
          reason: ' ruined lining ',
        ),
      );
      final saved = (await ledger.getAdjustment(id))!;
      expect(saved.kind, AdjustmentKind.penalty);
      expect(saved.amountPaise, 20000);
      expect(saved.reason, 'ruined lining');
      await ledger.deleteAdjustment(id);
      expect(await ledger.getAdjustment(id), isNull);
    });

    test('an amount of zero is refused', () {
      expect(
        () => ledger.saveAdjustment(
          Adjustment(
            karigarId: meena,
            date: DateTime(2026, 12, 6),
            kind: AdjustmentKind.bonus,
            amountPaise: 0,
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('khata', () {
    test('is empty for a new karigar', () async {
      expect(await ledger.ledger(meena), isEmpty);
    });

    test('lists earnings, payments, penalty and bonus with a running balance', () async {
      final (lotId, itemId) = await giveLot(meena);
      await receive(lotId, itemId, 30, DateTime(2026, 12, 3)); // +3000
      await ledger.savePayment(pay(meena, 100000, date: DateTime(2026, 12, 4))); // -1000
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          date: DateTime(2026, 12, 5),
          kind: AdjustmentKind.penalty,
          amountPaise: 20000,
          reason: 'stain',
        ),
      ); // -200
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          date: DateTime(2026, 12, 6),
          kind: AdjustmentKind.bonus,
          amountPaise: 5000,
        ),
      ); // +50

      final list = await ledger.ledger(meena);
      expect(list.map((e) => e.kind), [
        LedgerKind.earned,
        LedgerKind.payment,
        LedgerKind.penalty,
        LedgerKind.bonus,
      ]);
      expect(list.map((e) => e.signedPaise), [300000, -100000, -20000, 5000]);
      expect(list.map((e) => e.balanceAfter), [300000, 200000, 180000, 185000]);
      expect(list.first.billNo, '1');
      expect(list.first.goodQty, 30);
      expect(list[2].text, 'stain');
    });

    test('last balance equals the balance in the karigar list', () async {
      final (lotId, itemId) = await giveLot(meena);
      await receive(lotId, itemId, 40, DateTime(2026, 12, 3));
      await ledger.savePayment(pay(meena, 150000));
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          date: DateTime(2026, 12, 5),
          kind: AdjustmentKind.penalty,
          amountPaise: 30000,
        ),
      );
      final list = await ledger.ledger(meena);
      final summary = (await karigars.summary(meena))!;
      expect(list.last.balanceAfter, summary.balancePaise);
      expect(summary.balancePaise, 400000 - 150000 - 30000);
    });

    test('receipts without good pieces add no line', () async {
      final (lotId, itemId) = await giveLot(meena);
      await receipts.save(
        Receipt(
          lotId: lotId,
          date: DateTime(2026, 12, 3),
          lines: [ReceiptLine(lotItemId: itemId, repairQty: 5, wasteQty: 2, defectReason: 'x')],
        ),
      );
      expect(await ledger.ledger(meena), isEmpty);
    });

    test('one earned line per receipt, summing its items', () async {
      final lotId = await lots.create(
        Lot(
          karigarId: meena,
          billNo: '1',
          issueDate: DateTime(2026, 12, 1),
          items: const [
            LotItem(name: 'Clutch', qtyIssued: 10, ratePaise: 10000),
            LotItem(name: 'Kurti', qtyIssued: 10, ratePaise: 25000),
          ],
        ),
      );
      final items = (await lots.get(lotId))!.items;
      await receipts.save(
        Receipt(
          lotId: lotId,
          date: DateTime(2026, 12, 3),
          lines: [
            ReceiptLine(lotItemId: items[0].id!, goodQty: 5),
            ReceiptLine(lotItemId: items[1].id!, goodQty: 2),
          ],
        ),
      );
      final list = await ledger.ledger(meena);
      expect(list, hasLength(1));
      expect(list.single.signedPaise, 5 * 10000 + 2 * 25000);
      expect(list.single.goodQty, 7);
    });

    test('advance bigger than earnings shows a negative balance and carries on', () async {
      final (lot1, item1) = await giveLot(meena, billNo: '1', qty: 30);
      await ledger.savePayment(pay(meena, 500000, date: DateTime(2026, 12, 1))); // Rs 5000 advance
      await receive(lot1, item1, 30, DateTime(2026, 12, 4)); // earns Rs 3000

      var list = await ledger.ledger(meena);
      expect(list.last.balanceAfter, -200000); // Rs 2000 advance stays with her

      // Next order of Rs 3000: only Rs 1000 is left to pay.
      final (lot2, item2) = await giveLot(meena, billNo: '2', qty: 30);
      await receive(lot2, item2, 30, DateTime(2026, 12, 9));
      list = await ledger.ledger(meena);
      expect(list.last.balanceAfter, 100000);
      expect((await karigars.summary(meena))!.balancePaise, 100000);
    });

    test('entries on the same day keep the order they were entered', () async {
      await ledger.savePayment(pay(meena, 10000, date: DateTime(2026, 12, 5)));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await ledger.savePayment(pay(meena, 20000, date: DateTime(2026, 12, 5)));
      final list = await ledger.ledger(meena);
      expect(list.map((e) => e.signedPaise), [-10000, -20000]);
      expect(list.map((e) => e.balanceAfter), [-10000, -30000]);
    });

    test('shows the bill number of a linked payment; deleting the lot keeps the payment', () async {
      final (lotId, _) = await giveLot(meena, billNo: '7');
      await ledger.savePayment(pay(meena, 10000, lotId: lotId));
      expect((await ledger.ledger(meena)).single.billNo, '7');

      await lots.delete(lotId);
      final after = await ledger.ledger(meena);
      expect(after, hasLength(1));
      expect(after.single.billNo, isNull);
      expect(after.single.lotId, isNull);
    });

    test('two karigars never mix', () async {
      await ledger.savePayment(pay(meena, 10000));
      await ledger.savePayment(pay(asha, 99900));
      expect((await ledger.ledger(meena)).single.signedPaise, -10000);
      expect((await ledger.ledger(asha)).single.signedPaise, -99900);
    });
  });
}
