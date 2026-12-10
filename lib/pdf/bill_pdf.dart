import 'dart:typed_data';

import 'package:flutter/painting.dart' show TextAlign;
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
    required this.paperMobile,
    required this.paperNo,
    required this.paperDate,
    required this.paperName,
    required this.paperSr,
    required this.paperItemDetails,
    required this.paperQty,
    required this.paperRate,
    required this.paperAmount,
    required this.paperReceiverSign,
    required this.paperForShop,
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

  final String paperMobile;
  final String paperNo;
  final String paperDate;
  final String paperName;
  final String paperSr;
  final String paperItemDetails;
  final String paperQty;
  final String paperRate;
  final String paperAmount;
  final String paperReceiverSign;
  final String Function(String shop) paperForShop;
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
  paperMobile: 'Mo.',
  paperNo: 'No.',
  paperDate: 'Date :',
  paperName: 'Name',
  paperSr: 'Sr.',
  paperItemDetails: 'Item details',
  paperQty: 'Qty',
  paperRate: 'Rate',
  paperAmount: 'Amount ₹',
  paperReceiverSign: "Receiver's signature",
  paperForShop: (shop) => 'For $shop',
);

/// Number of ruled rows on the paper bill (at least 13, like the printed book).
int paddedRowCount(int itemCount, {int minRows = 13}) =>
    itemCount < minRows ? minRows : itemCount;

/// Draws a bill (one lot) or a day slip as an A5 portrait PDF.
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

  pw.Document buildDoc(ShapedTextCache cache) {
    final doc = pw.Document(
      title: data.fileName,
      author: data.shop.name,
    );

    final isLot = data.kind == BillKind.lot;

    pw.Widget header() {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pdfPaperHeader(cache, data.shop, l.paperMobile),
          pdfPaperMeta(
            cache,
            noLabel: isLot ? l.paperNo : l.slipTitle,
            noValue: isLot ? data.billNo : '',
            noIsRed: isLot,
            dateLabel: l.paperDate,
            dateValue: Dates.display(isLot ? data.issueDate! : data.day!),
            nameLabel: l.paperName,
            nameValue: data.karigarName,
          ),
        ],
      );
    }

    const right = pw.Alignment.centerRight;
    const left = pw.Alignment.centerLeft;
    const center = pw.Alignment.center;

    final widgets = <pw.Widget>[];

    // Paper-bill table (lot bill page 1).
    if (isLot) {
      final rowCount = paddedRowCount(data.items.length);
      final paperEarned = data.items.fold(0, (s, i) => s + i.earnedPaise);
      const cellPad = pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3);

      widgets.add(
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(8),
            1: pw.FlexColumnWidth(43),
            2: pw.FlexColumnWidth(15),
            3: pw.FlexColumnWidth(13),
            4: pw.FlexColumnWidth(21),
          },
          border: pw.TableBorder.all(color: pdfBrand, width: 0.6),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: pdfBrand),
              children: [
                for (final pair in [
                  (l.paperSr, center, TextAlign.center),
                  (l.paperItemDetails, left, TextAlign.left),
                  (l.paperQty, right, TextAlign.right),
                  (l.paperRate, right, TextAlign.right),
                  (l.paperAmount, right, TextAlign.right),
                ])
                  pw.Container(
                    alignment: pair.$2,
                    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: cache.text(
                      pair.$1,
                      fontSize: 8.5,
                      bold: true,
                      color: PdfColors.white,
                      align: pair.$3,
                    ),
                  ),
              ],
            ),
            for (var r = 0; r < rowCount; r++)
              pw.TableRow(
                children: r < data.items.length
                    ? [
                        pw.Container(
                          alignment: center,
                          padding: cellPad,
                          constraints: const pw.BoxConstraints(minHeight: 17),
                          child: cache.text('${r + 1}', fontSize: 8.5, align: TextAlign.center),
                        ),
                        pw.Container(
                          alignment: left,
                          padding: cellPad,
                          constraints: const pw.BoxConstraints(minHeight: 17),
                          child: cache.text(data.items[r].title, fontSize: 8.5, maxWidth: 145),
                        ),
                        pw.Container(
                          alignment: right,
                          padding: cellPad,
                          constraints: const pw.BoxConstraints(minHeight: 17),
                          child: cache.text('${data.items[r].good}', fontSize: 8.5, align: TextAlign.right),
                        ),
                        pw.Container(
                          alignment: right,
                          padding: cellPad,
                          constraints: const pw.BoxConstraints(minHeight: 17),
                          child: cache.text(
                            Money.format(data.items[r].ratePaise),
                            fontSize: 8.5,
                            align: TextAlign.right,
                          ),
                        ),
                        pw.Container(
                          alignment: right,
                          padding: cellPad,
                          constraints: const pw.BoxConstraints(minHeight: 17),
                          child: cache.text(
                            Money.format(data.items[r].earnedPaise),
                            fontSize: 8.5,
                            align: TextAlign.right,
                          ),
                        ),
                      ]
                    : [
                        for (var c = 0; c < 5; c++) pw.SizedBox(height: 17),
                      ],
              ),
          ],
        ),
      );

      // Jurisdiction + Total row (step 7).
      widgets.add(
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(79),
            1: pw.FlexColumnWidth(21),
          },
          border: const pw.TableBorder(
            left: pw.BorderSide(color: pdfBrand, width: 0.6),
            right: pw.BorderSide(color: pdfBrand, width: 0.6),
            bottom: pw.BorderSide(color: pdfBrand, width: 0.6),
            verticalInside: pw.BorderSide(color: pdfBrand, width: 0.6),
          ),
          children: [
            pw.TableRow(
              children: [
                pw.Container(
                  alignment: left,
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  child: pw.Text(
                    '* Subject to Bhuj Jurisdiction   * E. & O.E.',
                    style: const pw.TextStyle(fontSize: 7.5, color: pdfBrand),
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      cache.text(l.total, fontSize: 8, bold: true, color: pdfBrand),
                      cache.text(
                        Money.format(paperEarned),
                        fontSize: 8.5,
                        bold: true,
                        color: pdfBrand,
                        align: TextAlign.right,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );

      // Bottom signature box (step 8).
      widgets.add(
        pw.Container(
          height: 46,
          padding: const pw.EdgeInsets.fromLTRB(8, 6, 8, 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: pdfBrand, width: 0.6),
              right: pw.BorderSide(color: pdfBrand, width: 0.6),
              bottom: pw.BorderSide(color: pdfBrand, width: 0.6),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              cache.text(l.paperReceiverSign, fontSize: 8, color: pdfBrand),
              cache.text(
                l.paperForShop(data.shop.displayGujaratiName),
                fontSize: 8,
                bold: true,
                color: pdfBrand,
                maxWidth: 180,
                align: TextAlign.right,
              ),
            ],
          ),
        ),
      );

      // Full breakdown starts on the next page.
      widgets.add(pw.NewPage());
    }

    // Lot details & khata breakdown.
    if (isLot) {
      widgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [
              pdfKeyValue(cache, '${l.dateGiven}: ', Dates.display(data.issueDate!)),
              if (data.dueDate != null) pdfKeyValue(cache, '${l.dueDate}: ', Dates.display(data.dueDate!)),
              if (data.rawMaterialPaise > 0)
                pdfKeyValue(cache, '${l.rawMaterial}: ', Money.format(data.rawMaterialPaise)),
            ],
          ),
        ),
      );
    }

    // Items given (lot bill only).
    if (isLot && data.items.isNotEmpty) {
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
          widths: const {
            0: pw.FlexColumnWidth(2.6),
            1: pw.FlexColumnWidth(1.0),
            2: pw.FlexColumnWidth(1.0),
            3: pw.FlexColumnWidth(0.9),
            4: pw.FlexColumnWidth(1.0),
            5: pw.FlexColumnWidth(1.0),
            6: pw.FlexColumnWidth(1.2),
            7: pw.FlexColumnWidth(1.3),
          },
          maxWidths: const {0: 95},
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
        pw.Divider(color: pdfBrand, height: 10),
        pdfSumRow(cache, l.balanceNow, l.balanceText(data.balancePaise), strong: true),
      ]),
    );

    if (data.notes.trim().isNotEmpty) {
      widgets.add(pdfSection(cache, l.notes));
      widgets.add(cache.text(data.notes.trim(), fontSize: 10, maxWidth: 360));
    }

    doc.addPage(
      pw.MultiPage(
        pageTheme: pdfPaperPageTheme(baseFont, boldFont),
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
