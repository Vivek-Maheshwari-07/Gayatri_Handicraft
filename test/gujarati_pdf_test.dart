import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:purse_manager/core/dates.dart';
import 'package:purse_manager/data/bill.dart';
import 'package:purse_manager/data/helper.dart';
import 'package:purse_manager/data/ledger.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/l10n/app_localizations_gu.dart';
import 'package:purse_manager/pdf/bill_labels_l10n.dart';
import 'package:purse_manager/pdf/bill_pdf.dart';
import 'package:purse_manager/pdf/helper_slip_labels_l10n.dart';
import 'package:purse_manager/pdf/helper_slip_pdf.dart';
import 'package:purse_manager/pdf/shaped_text.dart';

void main() {
  late Uint8List regular;
  late Uint8List bold;
  late Uint8List logo;

  setUpAll(() async {
    await initializeDateFormatting();
    regular = File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync();
    bold = File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync();
    logo = File('assets/logo.png').readAsBytesSync();

    final guRegular = File('assets/fonts/NotoSansGujarati-Regular.ttf').readAsBytesSync();
    final guBold = File('assets/fonts/NotoSansGujarati-Bold.ttf').readAsBytesSync();
    final guLoader = FontLoader('NotoSansGujarati')
      ..addFont(Future.value(ByteData.sublistView(guRegular)))
      ..addFont(Future.value(ByteData.sublistView(guBold)));
    await guLoader.load();

    final robotoLoader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.sublistView(regular)))
      ..addFont(Future.value(ByteData.sublistView(bold)));
    await robotoLoader.load();
  });

  tearDown(() {
    Dates.locale = 'en';
  });

  test('ShapedTextCache routes Gujarati to image and Latin to text with stable keys', () async {
    expect(ShapedTextCache.hasGujarati('કાંતાબેન'), isTrue);
    expect(ShapedTextCache.hasGujarati('Meena ₹1,200'), isFalse);
    expect(ShapedTextCache.hasGujarati('કાંતાબેન ₹1,200'), isTrue);

    final cache = ShapedTextCache();
    final latin = cache.text('Meena ₹1,200');
    expect(latin, isA<pw.Text>());
    expect(cache.hasPending, isFalse);

    // Pass 1 records Gujarati text.
    final placeholder = cache.text('કાંતાબેન', fontSize: 14, bold: true);
    expect(placeholder, isA<pw.SizedBox>());
    expect(cache.hasPending, isTrue);

    // Same key again is idempotent.
    cache.text('કાંતાબેન', fontSize: 14, bold: true);
    await cache.renderPending();
    expect(cache.hasPending, isFalse);
    expect(cache.entryCount, 1);

    // Pass 2 returns pw.Image.
    final img = cache.text('કાંતાબેન', fontSize: 14, bold: true);
    expect(img, isA<pw.Image>());
  });

  testWidgets('renders Gujarati sample PNGs cleanly for visual verification', (tester) async {
    final samples = <String, String>{
      'name': 'કાંતાબેન',
      'reason': 'સિલાઈ ખામી (ક્ષ જ્ઞ ત્ર સ્ત)',
      'money': 'કુલ ₹1,200 બાકી',
      'note': 'આ લોટના બધા પર્સ સમયસર અને સારી સિલાઈ સાથે પાછા આપવાના છે. કોઈ ખામી હોય તો નોંધ લખવી.',
      'footer': 'તૈયાર કર્યા તારીખ 09 ડિસે 2026',
    };

    await tester.runAsync(() async {
      final cache = ShapedTextCache();
      for (final entry in samples.entries) {
        cache.text(
          entry.value,
          fontSize: entry.key == 'footer' ? 8 : 12,
          bold: entry.key == 'name',
          maxWidth: entry.key == 'note' ? 220 : null,
        );
      }
      await cache.renderPending();
      expect(cache.entryCount, samples.length);

      final outDir = Directory('${Directory.systemTemp.path}/gayatri_gu_samples');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);

      for (final entry in samples.entries) {
        final w = cache.text(
          entry.value,
          fontSize: entry.key == 'footer' ? 8 : 12,
          bold: entry.key == 'name',
          maxWidth: entry.key == 'note' ? 220 : null,
        );
        if (w is pw.Image) {
          File('${outDir.path}/${entry.key}.png').writeAsBytesSync((w.image as pw.MemoryImage).bytes);
        }
      }

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (final entry in samples.entries)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 8),
                  child: cache.text(
                    entry.value,
                    fontSize: entry.key == 'footer' ? 8 : 12,
                    bold: entry.key == 'name',
                    maxWidth: entry.key == 'note' ? 220 : null,
                  ),
                ),
            ],
          ),
        ),
      );
      final pdfBytes = await doc.save();
      expect(ascii.decode(pdfBytes.sublist(0, 4)), '%PDF');
      File('${outDir.path}/sample_gu.pdf').writeAsBytesSync(pdfBytes);
    });
  });

  testWidgets('builds valid Gujarati bill PDF and helper slip PDF with embedded images', (tester) async {
    await tester.runAsync(() async {
      Dates.locale = 'gu';
      final gu = AppLocalizationsGu();
      final billLabels = billLabelsFrom(gu);
      final slipLabels = helperSlipLabelsFrom(gu);

      final billData = BillData(
        kind: BillKind.lot,
        shop: const ShopInfo(
          name: 'ગાયત્રી હેન્ડીક્રાફ્ટ',
          phone: '6352077465',
          address: 'મેઇન રોડ, ઊંઝા',
        ),
        karigarName: 'કાંતાબેન',
        karigarPhone: '9876543210',
        karigarArea: 'ઊંઝા',
        generatedOn: DateTime(2026, 12, 9),
        billNo: '7',
        issueDate: DateTime(2026, 12, 1),
        dueDate: DateTime(2026, 12, 20),
        rawMaterialPaise: 150000,
        notes: 'સિલાઈ ખામી વગર સમયસર કામ પૂરું કરવું.',
        items: const [
          BillItemRow(
            title: 'ક્લચ પર્સ • લાલ • નાની',
            category: ItemCategory.purse,
            qtyIssued: 50,
            ratePaise: 10000,
            good: 40,
            repair: 5,
            waste: 2,
            pending: 8,
            earnedPaise: 400000,
          ),
        ],
        receipts: [
          BillReceipt(
            date: DateTime(2026, 12, 6),
            billNo: '7',
            lines: const [
              BillReceiptLine(
                title: 'ક્લચ પર્સ • લાલ • નાની',
                good: 40,
                repair: 5,
                waste: 2,
                reason: 'સિલાઈ ખામી',
                ratePaise: 10000,
              ),
            ],
          ),
        ],
        moneyRows: [
          BillMoneyRow(
            date: DateTime(2026, 12, 7),
            kind: BillMoneyKind.payment,
            upi: true,
            billNo: '7',
            text: 'એડવાન્સ ચુકવણી',
            signedPaise: -100000,
          ),
        ],
        previousBalancePaise: 0,
        earnedPaise: 400000,
        paidPaise: 100000,
        adjustmentPaise: 0,
        balancePaise: 300000,
      );

      final guBill = await buildBillPdf(billData, billLabels, regular: regular, bold: bold, logo: logo);
      expect(guBill, isNotEmpty);
      expect(ascii.decode(guBill.sublist(0, 4)), '%PDF');
      final enBill = await buildBillPdf(
        BillData(
          kind: BillKind.lot,
          shop: const ShopInfo(name: 'Gayatri Handicraft', phone: '6352077465', address: 'Main Road'),
          karigarName: 'Meena',
          karigarPhone: '9876543210',
          karigarArea: 'Unjha',
          generatedOn: DateTime(2026, 12, 9),
          billNo: '7',
          issueDate: DateTime(2026, 12, 1),
          items: const [
            BillItemRow(
              title: 'Clutch',
              category: ItemCategory.purse,
              qtyIssued: 50,
              ratePaise: 10000,
              good: 40,
              repair: 0,
              waste: 0,
              pending: 10,
              earnedPaise: 400000,
            ),
          ],
          receipts: const [],
          moneyRows: const [],
          previousBalancePaise: 0,
          earnedPaise: 400000,
          paidPaise: 0,
          adjustmentPaise: 0,
          balancePaise: 400000,
        ),
        englishBillLabels(),
        regular: regular,
        bold: bold,
      );
      expect(guBill.length, greaterThan(enBill.length));

      final slipData = HelperSlipData(
        shop: const ShopInfo(name: 'ગાયત્રી હેન્ડીક્રાફ્ટ', phone: '6352077465', address: 'મેઇન રોડ, ઊંઝા'),
        helperName: 'રમેશભાઈ',
        helperPhone: '9988776655',
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 7),
        generatedOn: DateTime(2026, 12, 9),
        days: [
          HelperDay(
            id: 1,
            helperId: 1,
            date: DateTime(2026, 12, 5),
            hours: 8,
            overtimeHours: 2,
            ratePaise: 6000,
          ),
        ],
        payments: [
          HelperPayment(
            id: 1,
            helperId: 1,
            date: DateTime(2026, 12, 6),
            amountPaise: 50000,
            mode: PaymentMode.cash,
            notes: 'પગાર ઉપાડ',
          ),
        ],
        previousBalancePaise: 0,
        earnedPaise: 60000,
        paidPaise: 50000,
        balancePaise: 10000,
        minutes: 600,
      );

      final guSlip = await buildHelperSlipPdf(slipData, slipLabels, regular: regular, bold: bold, logo: logo);
      expect(guSlip, isNotEmpty);
      expect(ascii.decode(guSlip.sublist(0, 4)), '%PDF');
      expect(ascii.decode(guSlip, allowInvalid: true), contains('/MediaBox[0 0 419.5'));

      // 20-item multi-page Gujarati lot bill with full ShopInfo & long names/notes.
      final bigLot = BillData(
        kind: BillKind.lot,
        shop: const ShopInfo(
          name: 'Gayatri Handicraft',
          gujaratiName: 'ગાયત્રી હેન્ડીક્રાફ્ટ',
          tagline: 'પર્સ, કુર્તી અને કોટ સૂટના ઉત્પાદક',
          phone: '6352077465',
          phone2: '9876500000',
          email: 'shop@example.com',
          address: 'મેઇન રોડ, ઊંઝા',
        ),
        karigarName: 'કાંતાબેન',
        generatedOn: DateTime(2026, 12, 10),
        billNo: '12',
        issueDate: DateTime(2026, 12, 1),
        notes: 'બધા પીસ સમયસર અને સારી સિલાઈ સાથે આપવા.',
        items: [
          for (var i = 1; i <= 20; i++)
            BillItemRow(
              title: 'ક્લચ પર્સ વેરાયટી નંબર $i • લાલ અને સોનેરી બોર્ડર',
              category: ItemCategory.purse,
              qtyIssued: 20,
              ratePaise: 10000,
              good: i == 2 ? 0 : 15,
              repair: 2,
              waste: 0,
              pending: 5,
              earnedPaise: i == 2 ? 0 : 150000,
            ),
        ],
        previousBalancePaise: 0,
        earnedPaise: 2850000,
        paidPaise: 0,
        adjustmentPaise: 0,
        balancePaise: 2850000,
      );
      final bigBill = await buildBillPdf(bigLot, billLabels, regular: regular, bold: bold);
      final bigText = ascii.decode(bigBill, allowInvalid: true);
      expect(bigText.substring(0, 4), '%PDF');
      expect(RegExp(r'/Type\s*/Page\b').allMatches(bigText).length, greaterThan(1));

      // Gujarati day slip.
      final daySlip = await buildBillPdf(
        BillData(
          kind: BillKind.day,
          shop: bigLot.shop,
          karigarName: 'કાંતાબેન',
          generatedOn: DateTime(2026, 12, 10),
          day: DateTime(2026, 12, 10),
          receipts: billData.receipts,
          previousBalancePaise: 0,
          earnedPaise: 400000,
          paidPaise: 0,
          adjustmentPaise: 0,
          balancePaise: 400000,
        ),
        billLabels,
        regular: regular,
        bold: bold,
      );
      expect(ascii.decode(daySlip.sublist(0, 4)), '%PDF');
    });
  });
}
