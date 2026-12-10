import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/dates.dart';
import '../core/money.dart';
import '../data/bill.dart';
import 'pdf_parts.dart';
import 'shaped_text.dart';

/// All words printed on a bill. Filled from the app's translations so the bill
/// follows the app language.
class BillLabels {
  const BillLabels({
    required this.billTitle,
    required this.slipTitle,
    required this.billNo,
    required this.karigar,
    required this.phone,
    required this.dateGiven,
    required this.dueDate,
    required this.rawMaterial,
    required this.date,
    required this.item,
    required this.given,
    required this.rate,
    required this.good,
    required this.repair,
    required this.waste,
    required this.pending,
    required this.amount,
    required this.reason,
    required this.bill,
    required this.itemsSection,
    required this.receivedSection,
    required this.moneySection,
    required this.payment,
    required this.penalty,
    required this.bonus,
    required this.upi,
    required this.previousBalance,
    required this.earned,
    required this.adjustments,
    required this.paid,
    required this.balanceNow,
    required this.notes,
    required this.total,
    required this.balanceText,
    required this.forBillText,
    required this.preparedText,
  });

  final String billTitle;
  final String slipTitle;
  final String billNo;
  final String karigar;
  final String phone;
  final String dateGiven;
  final String dueDate;
  final String rawMaterial;
  final String date;
  final String item;
  final String given;
  final String rate;
  final String good;
  final String repair;
  final String waste;
  final String pending;
  final String amount;
  final String reason;
  final String bill;
  final String itemsSection;
  final String receivedSection;
  final String moneySection;
  final String payment;
  final String penalty;
  final String bonus;
  final String upi;
  final String previousBalance;
  final String earned;
  final String adjustments;
  final String paid;
  final String balanceNow;
  final String notes;
  final String total;

  /// "To pay ₹100", "Advance ₹100" or "Settled".
  final String Function(int paise) balanceText;

  /// "for bill 3"
  final String Function(String billNo) forBillText;

  /// "Prepared on 09 Dec 2026"
  final String Function(String date) preparedText;
}

/// Plain English labels, used in tests.
BillLabels englishBillLabels() => BillLabels(
  billTitle: 'BILL',
  slipTitle: 'DAILY SLIP',
  billNo: 'Bill no.',
  karigar: 'Karigar',
  phone: 'Phone',
  dateGiven: 'Date given',
  dueDate: 'Due date',
  rawMaterial: 'Raw material',
  date: 'Date',
  item: 'Item',
  given: 'Given',
  rate: 'Rate',
  good: 'Good',
  repair: 'Repair',
  waste: 'Waste',
  pending: 'Pending',
  amount: 'Amount',
  reason: 'Reason',
  bill: 'Bill',
  itemsSection: 'Items given',
  receivedSection: 'Pieces received',
  moneySection: 'Payments, penalty and bonus',
  payment: 'Payment',
  penalty: 'Penalty',
  bonus: 'Bonus',
  upi: 'UPI',
  previousBalance: 'Previous balance',
  earned: 'Earned',
  adjustments: 'Bonus − penalty',
  paid: 'Paid',
  balanceNow: 'Balance now',
  notes: 'Notes',
  total: 'Total',
  balanceText: (p) => p > 0
      ? 'To pay ${Money.format(p)}'
      : p < 0
      ? 'Advance ${Money.format(-p)}'
      : 'Settled',
  forBillText: (n) => 'for bill $n',
  preparedText: (d) => 'Prepared on $d',
);

/// Draws a bill (one lot) or a day slip as an A4 PDF.
///
/// [regular] and [bold] are TrueType fonts that contain the ₹ sign;
/// [logo] is an optional PNG or JPEG.
Future<Uint8List> buildBillPdf(
  BillData data,
  BillLabels l, {
  required Uint8List regular,
  required Uint8List bold,
  Uint8List? logo,
}) async {
  final baseFont = pw.Font.ttf(ByteData.sublistView(regular));
  final boldFont = pw.Font.ttf(ByteData.sublistView(bold));
  final logoImage = logo == null ? null : pw.MemoryImage(logo);

  pw.Document buildDoc(ShapedTextCache cache) {
    final doc = pw.Document(
      title: data.fileName,
      author: data.shop.name,
      theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
    );

    pw.Widget header() {
      final isLot = data.kind == BillKind.lot;
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pdfShopHeader(
            cache,
            data.shop,
            l.phone,
            logo: logoImage,
            rightSide: [
              cache.text(isLot ? l.billTitle : l.slipTitle, fontSize: 16, bold: true),
              if (isLot)
                cache.text('${l.billNo} ${data.billNo}', fontSize: 13, bold: true, color: pdfMaroon)
              else
                cache.text(Dates.display(data.day!), fontSize: 13, bold: true, color: pdfMaroon),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: pdfMaroon, thickness: 1.5),
          pw.SizedBox(height: 4),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    cache.text(l.karigar, fontSize: 9, color: pdfGrey),
                    cache.text(data.karigarName, fontSize: 14, bold: true, maxWidth: 280),
                    if (data.karigarArea.isNotEmpty)
                      cache.text(data.karigarArea, fontSize: 10, maxWidth: 280),
                    if (data.karigarPhone.isNotEmpty)
                      cache.text('${l.phone}: ${data.karigarPhone}', fontSize: 10, maxWidth: 280),
                  ],
                ),
              ),
              if (isLot)
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pdfKeyValue(cache, '${l.dateGiven}: ', Dates.display(data.issueDate!)),
                    if (data.dueDate != null) pdfKeyValue(cache, '${l.dueDate}: ', Dates.display(data.dueDate!)),
                    if (data.rawMaterialPaise > 0)
                      pdfKeyValue(cache, '${l.rawMaterial}: ', Money.format(data.rawMaterialPaise)),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 12),
        ],
      );
    }

    const right = pw.Alignment.centerRight;
    const left = pw.Alignment.centerLeft;

    final widgets = <pw.Widget>[];

    // Items given (lot bill only).
    if (data.kind == BillKind.lot && data.items.isNotEmpty) {
      final given = data.items.fold(0, (s, i) => s + i.qtyIssued);
      final good = data.items.fold(0, (s, i) => s + i.good);
      final repair = data.items.fold(0, (s, i) => s + i.repair);
      final waste = data.items.fold(0, (s, i) => s + i.waste);
      final pending = data.items.fold(0, (s, i) => s + i.pending);
      widgets.add(pdfSection(cache, l.itemsSection));
      widgets.add(
        pdfTable(
          cache,
          headers: [l.item, l.given, l.rate, l.good, l.repair, l.waste, l.pending, l.amount],
          rows: [
            for (final i in data.items)
              [
                i.title,
                '${i.qtyIssued}',
                Money.format(i.ratePaise),
                '${i.good}',
                '${i.repair}',
                '${i.waste}',
                '${i.pending}',
                Money.format(i.earnedPaise),
              ],
          ],
          footer: [
            l.total,
            '$given',
            '',
            '$good',
            '$repair',
            '$waste',
            '$pending',
            Money.format(data.items.fold(0, (s, i) => s + i.earnedPaise)),
          ],
          align: {0: left, 1: right, 2: right, 3: right, 4: right, 5: right, 6: right, 7: right},
          widths: {0: const pw.FlexColumnWidth(3.2)},
          maxWidths: const {0: 150},
        ),
      );
    }

    // Pieces received.
    final receiptRows = <List<String>>[];
    for (final r in data.receipts) {
      for (final line in r.lines) {
        final isDay = data.kind == BillKind.day;
        receiptRows.add([
          Dates.display(r.date),
          if (isDay) r.billNo,
          line.title,
          '${line.good}',
          '${line.repair}',
          '${line.waste}',
          line.reason,
          Money.format(line.earnedPaise),
        ]);
      }
    }
    if (receiptRows.isNotEmpty) {
      final isDay = data.kind == BillKind.day;
      widgets.add(pdfSection(cache, l.receivedSection));
      widgets.add(
        pdfTable(
          cache,
          headers: [
            l.date,
            if (isDay) l.bill,
            l.item,
            l.good,
            l.repair,
            l.waste,
            l.reason,
            l.amount,
          ],
          rows: receiptRows,
          align: {
            0: left,
            1: left,
            if (isDay) 2: left,
            (isDay ? 3 : 2): right,
            (isDay ? 4 : 3): right,
            (isDay ? 5 : 4): right,
            (isDay ? 6 : 5): left,
            (isDay ? 7 : 6): right,
          },
          widths: {(isDay ? 2 : 1): const pw.FlexColumnWidth(2.4), (isDay ? 6 : 5): const pw.FlexColumnWidth(2)},
          maxWidths: {(isDay ? 2 : 1): 120, (isDay ? 6 : 5): 110},
        ),
      );
    }

    // Payments, penalties, bonuses.
    if (data.moneyRows.isNotEmpty) {
      String type(BillMoneyRow m) => switch (m.kind) {
        BillMoneyKind.payment => m.upi ? '${l.payment} • ${l.upi}' : l.payment,
        BillMoneyKind.penalty => l.penalty,
        BillMoneyKind.bonus => l.bonus,
      };
      String note(BillMoneyRow m) {
        final parts = [
          if (data.kind == BillKind.day && m.billNo != null) l.forBillText(m.billNo!),
          if (m.text.isNotEmpty) m.text,
        ];
        return parts.join(' • ');
      }

      widgets.add(pdfSection(cache, l.moneySection));
      widgets.add(
        pdfTable(
          cache,
          headers: [l.date, '', l.reason, l.amount],
          rows: [
            for (final m in data.moneyRows)
              [Dates.display(m.date), type(m), note(m), pdfSignedMoney(m.signedPaise)],
          ],
          align: {0: left, 1: left, 2: left, 3: right},
          widths: {2: const pw.FlexColumnWidth(2.5)},
          maxWidths: const {1: 90, 2: 200},
        ),
      );
    }

    // Money summary.
    widgets.add(pw.SizedBox(height: 14));
    widgets.add(
      pdfSummaryBox([
        pdfSumRow(cache, l.previousBalance, l.balanceText(data.previousBalancePaise)),
        pdfSumRow(cache, l.earned, pdfSignedMoney(data.earnedPaise)),
        if (data.adjustmentPaise != 0) pdfSumRow(cache, l.adjustments, pdfSignedMoney(data.adjustmentPaise)),
        pdfSumRow(cache, l.paid, data.paidPaise == 0 ? Money.format(0) : pdfSignedMoney(-data.paidPaise)),
        pw.Divider(color: pdfMaroon, height: 10),
        pdfSumRow(cache, l.balanceNow, l.balanceText(data.balancePaise), strong: true),
      ]),
    );

    if (data.notes.trim().isNotEmpty) {
      widgets.add(pdfSection(cache, l.notes));
      widgets.add(cache.text(data.notes.trim(), fontSize: 10, maxWidth: 520));
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => context.pageNumber == 1 ? header() : pw.SizedBox(),
        footer: (context) => pdfFooter(cache, context, l.preparedText(Dates.display(data.generatedOn))),
        build: (context) => widgets,
      ),
    );
    return doc;
  }

  final cache = ShapedTextCache();
  final pass1 = await buildDoc(cache).save();
  if (!cache.hasPending) return pass1;
  await cache.renderPending();
  return buildDoc(cache).save();
}
