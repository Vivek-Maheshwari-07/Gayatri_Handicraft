import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/dates.dart';
import '../core/money.dart';
import '../data/bill.dart';
import 'pdf_parts.dart';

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
  final doc = pw.Document(
    title: data.fileName,
    author: data.shop.name,
    theme: pw.ThemeData.withFont(
      base: pw.Font.ttf(ByteData.sublistView(regular)),
      bold: pw.Font.ttf(ByteData.sublistView(bold)),
    ),
  );
  final logoImage = logo == null ? null : pw.MemoryImage(logo);

  pw.Widget header() {
    final isLot = data.kind == BillKind.lot;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logoImage != null) ...[
              pw.SizedBox(width: 56, height: 56, child: pw.Image(logoImage)),
              pw.SizedBox(width: 12),
            ],
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    data.shop.name,
                    style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: pdfMaroon),
                  ),
                  if (data.shop.address.isNotEmpty)
                    pw.Text(data.shop.address, style: const pw.TextStyle(fontSize: 10)),
                  if (data.shop.phone.isNotEmpty)
                    pw.Text('${l.phone}: ${data.shop.phone}', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  isLot ? l.billTitle : l.slipTitle,
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
                if (isLot)
                  pw.Text(
                    '${l.billNo} ${data.billNo}',
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: pdfMaroon),
                  )
                else
                  pw.Text(Dates.display(data.day!), style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: pdfMaroon)),
              ],
            ),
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
                  pw.Text(l.karigar, style: const pw.TextStyle(fontSize: 9, color: pdfGrey)),
                  pw.Text(data.karigarName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  if (data.karigarArea.isNotEmpty)
                    pw.Text(data.karigarArea, style: const pw.TextStyle(fontSize: 10)),
                  if (data.karigarPhone.isNotEmpty)
                    pw.Text('${l.phone}: ${data.karigarPhone}', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
            if (isLot)
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pdfKeyValue('${l.dateGiven}: ', Dates.display(data.issueDate!)),
                  if (data.dueDate != null) pdfKeyValue('${l.dueDate}: ', Dates.display(data.dueDate!)),
                  if (data.rawMaterialPaise > 0) pdfKeyValue('${l.rawMaterial}: ', Money.format(data.rawMaterialPaise)),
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
    widgets.add(pdfSection(l.itemsSection));
    widgets.add(
      pdfTable(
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
    widgets.add(pdfSection(l.receivedSection));
    widgets.add(
      pdfTable(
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

    widgets.add(pdfSection(l.moneySection));
    widgets.add(
      pdfTable(
        headers: [l.date, '', l.reason, l.amount],
        rows: [
          for (final m in data.moneyRows)
            [Dates.display(m.date), type(m), note(m), pdfSignedMoney(m.signedPaise)],
        ],
        align: {0: left, 1: left, 2: left, 3: right},
        widths: {2: const pw.FlexColumnWidth(2.5)},
      ),
    );
  }

  // Money summary.
  widgets.add(pw.SizedBox(height: 14));
  widgets.add(
    pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 270,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: pdfLight,
          border: pw.Border.all(color: pdfLine),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            pdfSumRow(l.previousBalance, l.balanceText(data.previousBalancePaise)),
            pdfSumRow(l.earned, pdfSignedMoney(data.earnedPaise)),
            if (data.adjustmentPaise != 0) pdfSumRow(l.adjustments, pdfSignedMoney(data.adjustmentPaise)),
            pdfSumRow(l.paid, data.paidPaise == 0 ? Money.format(0) : pdfSignedMoney(-data.paidPaise)),
            pw.Divider(color: pdfMaroon, height: 10),
            pdfSumRow(l.balanceNow, l.balanceText(data.balancePaise), strong: true),
          ],
        ),
      ),
    ),
  );

  if (data.notes.trim().isNotEmpty) {
    widgets.add(pdfSection(l.notes));
    widgets.add(pw.Text(data.notes.trim(), style: const pw.TextStyle(fontSize: 10)));
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      header: (context) => context.pageNumber == 1 ? header() : pw.SizedBox(),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            l.preparedText(Dates.display(data.generatedOn)),
            style: const pw.TextStyle(fontSize: 8, color: pdfGrey),
          ),
          pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: pdfGrey),
          ),
        ],
      ),
      build: (context) => widgets,
    ),
  );

  return doc.save();
}
