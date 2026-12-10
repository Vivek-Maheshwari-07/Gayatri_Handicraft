import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/bill.dart';
import 'package:purse_manager/data/bill_repository.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/ledger.dart';
import 'package:purse_manager/data/ledger_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt.dart';
import 'package:purse_manager/data/receipt_repository.dart';
import 'package:purse_manager/pdf/bill_pdf.dart';
import 'package:purse_manager/pdf/pdf_parts.dart';
import 'package:purse_manager/pdf/shaped_text.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late BillRepository bills;
  late LedgerRepository ledger;
  late LotRepository lots;
  late ReceiptRepository receipts;
  late int meena;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    bills = BillRepository(db);
    ledger = LedgerRepository(db);
    lots = LotRepository(db);
    receipts = ReceiptRepository(db);
    meena = await KarigarRepository(db).save(
      const Karigar(name: 'Meena', phone: '9876543210', area: 'Unjha'),
    );
  });

  tearDown(() async => db.close());

  Future<(int, int)> giveLot(String billNo, {int qty = 50, int rate = 10000, DateTime? due}) async {
    final lotId = await lots.create(
      Lot(
        karigarId: meena,
        billNo: billNo,
        issueDate: DateTime(2026, 12, 1),
        dueDate: due,
        rawMaterialPaise: 150000,
        notes: 'Handle with care',
        items: [
          LotItem(name: 'Clutch', variety: 'red', size: 'small', qtyIssued: qty, ratePaise: rate),
        ],
      ),
    );
    return (lotId, (await lots.get(lotId))!.items.single.id!);
  }

  Future<void> receive(int lotId, int itemId, DateTime date, {int good = 0, int repair = 0, int waste = 0}) {
    return receipts.save(
      Receipt(
        lotId: lotId,
        date: date,
        lines: [
          ReceiptLine(
            lotItemId: itemId,
            goodQty: good,
            repairQty: repair,
            wasteQty: waste,
            defectReason: (repair + waste) > 0 ? 'Stitching' : '',
          ),
        ],
      ),
    );
  }

  Future<void> pay(int paise, DateTime date, {int? lotId, PaymentMode mode = PaymentMode.cash}) {
    return ledger.savePayment(
      Payment(karigarId: meena, lotId: lotId, date: date, amountPaise: paise, mode: mode),
    );
  }

  group('shop details', () {
    test('name, phone and an empty address come from the settings', () async {
      final shop = await bills.shop();
      expect(shop.name, 'Gayatri Handicraft');
      expect(shop.phone, '6352077465');
      expect(shop.address, '');
    });

    test('the address can be saved and changed', () async {
      await bills.saveAddress('  Main Road, Unjha  ');
      expect((await bills.shop()).address, 'Main Road, Unjha');
      await bills.saveAddress('New Market, Unjha');
      expect((await bills.shop()).address, 'New Market, Unjha');
    });

    test('new shop details save, load, omit empty, and round-trip in backup', () async {
      await bills.saveDetails(
        gujaratiName: '  ગાયત્રી હેન્ડીક્રાફ્ટ  ',
        tagline: '  Purses & Kurtis  ',
        phone2: ' 9876500000 ',
        email: ' shop@example.com ',
        address: ' Market Road ',
      );
      final s = await bills.shop();
      expect(s.gujaratiName, 'ગાયત્રી હેન્ડીક્રાફ્ટ');
      expect(s.displayGujaratiName, 'ગાયત્રી હેન્ડીક્રાફ્ટ');
      expect(s.tagline, 'Purses & Kurtis');
      expect(s.phone2, '9876500000');
      expect(s.email, 'shop@example.com');
      expect(s.address, 'Market Road');

      final json = await BackupService(db).export();
      await bills.saveDetails(
        gujaratiName: '',
        tagline: '',
        phone2: '',
        email: '',
        address: '',
      );
      expect((await bills.shop()).displayGujaratiName, 'Gayatri Handicraft');

      await BackupService(db).restore(json);
      final restored = await bills.shop();
      expect(restored.gujaratiName, 'ગાયત્રી હેન્ડીક્રાફ્ટ');
      expect(restored.tagline, 'Purses & Kurtis');
      expect(restored.phone2, '9876500000');
      expect(restored.email, 'shop@example.com');
      expect(restored.address, 'Market Road');
    });

    test('saveDetails round-trips shop_name and shop_phone and survives backup', () async {
      await bills.saveDetails(
        name: '  New Gayatri Shop  ',
        phone: ' 9876543210 ',
        gujaratiName: '',
        tagline: '',
        phone2: '',
        email: '',
        address: '',
      );
      final saved = await bills.shop();
      expect(saved.name, 'New Gayatri Shop');
      expect(saved.phone, '9876543210');

      final json = await BackupService(db).export();
      await bills.saveDetails(
        name: 'Other Shop',
        phone: '9999999999',
        gujaratiName: '',
        tagline: '',
        phone2: '',
        email: '',
        address: '',
      );
      await BackupService(db).restore(json);
      final restored = await bills.shop();
      expect(restored.name, 'New Gayatri Shop');
      expect(restored.phone, '9876543210');
    });
  });

  group('bill of a lot', () {
    test('does not exist for an unknown lot', () async {
      expect(await bills.forLot(999), isNull);
    });

    test('lists items, receipts, linked payments and the money summary', () async {
      final (lotId, itemId) = await giveLot('7', due: DateTime(2026, 12, 20));
      await receive(lotId, itemId, DateTime(2026, 12, 3), good: 30, repair: 5);
      await receive(lotId, itemId, DateTime(2026, 12, 6), good: 10, waste: 2);
      await pay(100000, DateTime(2026, 12, 4), lotId: lotId, mode: PaymentMode.upi);
      await ledger.saveAdjustment(
        Adjustment(
          karigarId: meena,
          lotId: lotId,
          date: DateTime(2026, 12, 6),
          kind: AdjustmentKind.penalty,
          amountPaise: 20000,
          reason: 'stain',
        ),
      );

      final bill = (await bills.forLot(lotId, today: DateTime(2026, 12, 10)))!;
      expect(bill.kind, BillKind.lot);
      expect(bill.billNo, '7');
      expect(bill.karigarName, 'Meena');
      expect(bill.karigarArea, 'Unjha');
      expect(bill.rawMaterialPaise, 150000);
      expect(bill.dueDate, DateTime(2026, 12, 20));
      expect(bill.notes, 'Handle with care');

      final item = bill.items.single;
      expect(item.title, 'Clutch • red • small');
      expect([item.qtyIssued, item.good, item.repair, item.waste, item.pending], [50, 40, 5, 2, 8]);
      expect(item.earnedPaise, 400000);

      // Oldest receipt first, each with its reason.
      expect(bill.receipts.map((r) => r.date), [DateTime(2026, 12, 3), DateTime(2026, 12, 6)]);
      expect(bill.receipts.first.lines.single.reason, 'Stitching');
      expect(bill.receipts.first.earnedPaise, 300000);

      expect(bill.moneyRows.map((m) => m.kind), [BillMoneyKind.payment, BillMoneyKind.penalty]);
      expect(bill.moneyRows.first.upi, isTrue);
      expect(bill.moneyRows.last.text, 'stain');

      expect(bill.earnedPaise, 400000);
      expect(bill.paidPaise, 100000);
      expect(bill.adjustmentPaise, -20000);
      expect(bill.previousBalancePaise, 0);
      expect(bill.balancePaise, 280000);
      // The parts always add up to the total.
      expect(
        bill.previousBalancePaise + bill.earnedPaise + bill.adjustmentPaise - bill.paidPaise,
        bill.balancePaise,
      );
    });

    test('previous balance holds the rest of the khata, and an advance shows as minus', () async {
      // An advance of Rs 5,000 that is not linked to any bill.
      await pay(500000, DateTime(2026, 11, 20));
      final (lotId, itemId) = await giveLot('1', qty: 30);
      await receive(lotId, itemId, DateTime(2026, 12, 3), good: 30); // earns Rs 3,000

      final bill = (await bills.forLot(lotId))!;
      expect(bill.previousBalancePaise, -500000);
      expect(bill.earnedPaise, 300000);
      expect(bill.paidPaise, 0);
      expect(bill.balancePaise, -200000); // Rs 2,000 advance stays with her
      expect(
        bill.previousBalancePaise + bill.earnedPaise + bill.adjustmentPaise - bill.paidPaise,
        bill.balancePaise,
      );
    });

    test('other bills of the same karigar go into the previous balance', () async {
      final (lot1, item1) = await giveLot('1', qty: 10);
      await receive(lot1, item1, DateTime(2026, 12, 2), good: 10); // Rs 1,000
      final (lot2, item2) = await giveLot('2', qty: 20);
      await receive(lot2, item2, DateTime(2026, 12, 5), good: 20); // Rs 2,000

      final bill2 = (await bills.forLot(lot2))!;
      expect(bill2.previousBalancePaise, 100000);
      expect(bill2.earnedPaise, 200000);
      expect(bill2.balancePaise, 300000);
    });

    test('file name is safe and readable', () async {
      final (lotId, _) = await giveLot('A/7');
      expect((await bills.forLot(lotId))!.fileName, 'Bill-A_7-Meena.pdf');
    });
  });

  group('day slip', () {
    test('does not exist for an unknown karigar', () async {
      expect(await bills.forDay(999, DateTime(2026, 12, 3)), isNull);
    });

    test('shows only that day, with the balance before and after', () async {
      final (lotId, itemId) = await giveLot('1');
      await pay(50000, DateTime(2026, 12, 2)); // before: -500
      await receive(lotId, itemId, DateTime(2026, 12, 3), good: 20); // +2000
      await pay(100000, DateTime(2026, 12, 3), lotId: lotId); // -1000
      await receive(lotId, itemId, DateTime(2026, 12, 5), good: 5); // later day

      final slip = (await bills.forDay(meena, DateTime(2026, 12, 3)))!;
      expect(slip.kind, BillKind.day);
      expect(slip.day, DateTime(2026, 12, 3));
      expect(slip.receipts, hasLength(1));
      expect(slip.receipts.single.billNo, '1');
      expect(slip.receipts.single.lines.single.good, 20);
      expect(slip.moneyRows, hasLength(1));
      expect(slip.moneyRows.single.billNo, '1');

      expect(slip.previousBalancePaise, -50000);
      expect(slip.earnedPaise, 200000);
      expect(slip.paidPaise, 100000);
      expect(slip.balancePaise, 50000);
      expect(slip.fileName, 'Slip-2026-12-03-Meena.pdf');
    });

    test('a day with nothing in it still shows the balance', () async {
      await pay(50000, DateTime(2026, 12, 2));
      final slip = (await bills.forDay(meena, DateTime(2026, 12, 9)))!;
      expect(slip.receipts, isEmpty);
      expect(slip.moneyRows, isEmpty);
      expect(slip.previousBalancePaise, -50000);
      expect(slip.balancePaise, -50000);
    });
  });

  group('pdf', () {
    late Uint8List regular;
    late Uint8List bold;
    late Uint8List logo;

    setUpAll(() {
      regular = File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync();
      bold = File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync();
      logo = File('assets/logo.png').readAsBytesSync();
    });

    test('a lot bill becomes a PDF file', () async {
      await bills.saveAddress('Main Road, Unjha');
      final (lotId, itemId) = await giveLot('7', due: DateTime(2026, 12, 20));
      await receive(lotId, itemId, DateTime(2026, 12, 3), good: 30, repair: 5);
      await pay(100000, DateTime(2026, 12, 4), lotId: lotId);

      final data = (await bills.forLot(lotId))!;
      final bytes = await buildBillPdf(
        data,
        englishBillLabels(),
        regular: regular,
        bold: bold,
        logo: logo,
      );
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      expect(bytes.length, greaterThan(5000));
      // Page size is A5 portrait (419.53 x 595.28 pt).
      expect(String.fromCharCodes(bytes), contains('/MediaBox[0 0 419.5'));
    });

    test('paddedRowCount pads to at least 13 rows', () {
      expect(paddedRowCount(0), 13);
      expect(paddedRowCount(2), 13);
      expect(paddedRowCount(13), 13);
      expect(paddedRowCount(20), 20);
    });

    test('a bill without logo and a day slip also work', () async {
      final (lotId, itemId) = await giveLot('1');
      await receive(lotId, itemId, DateTime(2026, 12, 3), good: 3);

      final bill = await buildBillPdf(
        (await bills.forLot(lotId))!,
        englishBillLabels(),
        regular: regular,
        bold: bold,
      );
      final slip = await buildBillPdf(
        (await bills.forDay(meena, DateTime(2026, 12, 3)))!,
        englishBillLabels(),
        regular: regular,
        bold: bold,
        logo: logo,
      );
      expect(String.fromCharCodes(bill.sublist(0, 5)), '%PDF-');
      expect(String.fromCharCodes(slip.sublist(0, 5)), '%PDF-');
    });

    test('a long bill runs over several pages without error', () async {
      final lotId = await lots.create(
        Lot(
          karigarId: meena,
          billNo: '9',
          issueDate: DateTime(2026, 12, 1),
          items: [
            for (var i = 1; i <= 40; i++)
              LotItem(name: 'Item $i', qtyIssued: 10, ratePaise: 5000 + i),
          ],
        ),
      );
      final items = (await lots.get(lotId))!.items;
      await receipts.save(
        Receipt(
          lotId: lotId,
          date: DateTime(2026, 12, 3),
          lines: [for (final it in items) ReceiptLine(lotItemId: it.id!, goodQty: 4)],
        ),
      );
      final bytes = await buildBillPdf(
        (await bills.forLot(lotId))!,
        englishBillLabels(),
        regular: regular,
        bold: bold,
        logo: logo,
      );
      // More than one page object in the file.
      final text = String.fromCharCodes(bytes);
      expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, greaterThan(1));
    });

    test('pdfPaperHeader omits indigo box when gujaratiName is empty', () {
      bool hasIndigoBox(pw.Widget? root) {
        if (root == null) return false;
        if (root is pw.Container) {
          final d = root.decoration;
          if (d is pw.BoxDecoration && d.color == pdfBrand && root.padding != null) {
            return true;
          }
        }
        if (root is pw.Padding) return hasIndigoBox(root.child);
        if (root is pw.Center) return hasIndigoBox(root.child);
        if (root is pw.Column) return root.children.any(hasIndigoBox);
        return false;
      }

      final withoutGu = pdfPaperHeader(
        ShapedTextCache(),
        const ShopInfo(name: 'Gayatri Handicraft', gujaratiName: ''),
        'Mo.',
      );
      expect(hasIndigoBox(withoutGu), isFalse);

      final withGu = pdfPaperHeader(
        ShapedTextCache(),
        const ShopInfo(name: 'Gayatri Handicraft', gujaratiName: 'ગાયત્રી હેન્ડીક્રાફ્ટ'),
        'Mo.',
      );
      expect(hasIndigoBox(withGu), isTrue);
    });
  });
}
