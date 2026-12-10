import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/dates.dart';
import '../core/hours.dart';
import '../core/money.dart';
import '../data/helper.dart';
import 'pdf_parts.dart';
import 'shaped_text.dart';

/// Words printed on a helper slip, filled from the app's translations.
class HelperSlipLabels {
  const HelperSlipLabels({
    required this.title,
    required this.helper,
    required this.phone,
    required this.period,
    required this.daysSection,
    required this.paymentsSection,
    required this.date,
    required this.hours,
    required this.overtime,
    required this.totalHours,
    required this.rate,
    required this.amount,
    required this.payment,
    required this.upi,
    required this.reason,
    required this.total,
    required this.previousBalance,
    required this.earned,
    required this.paid,
    required this.balanceNow,
    required this.balanceText,
    required this.preparedText,
  });

  final String title;
  final String helper;
  final String phone;
  final String period;
  final String daysSection;
  final String paymentsSection;
  final String date;
  final String hours;
  final String overtime;
  final String totalHours;
  final String rate;
  final String amount;
  final String payment;
  final String upi;
  final String reason;
  final String total;
  final String previousBalance;
  final String earned;
  final String paid;
  final String balanceNow;
  final String Function(int paise) balanceText;
  final String Function(String date) preparedText;
}

/// Plain English labels, used in tests.
HelperSlipLabels englishHelperSlipLabels() => HelperSlipLabels(
  title: 'HELPER SLIP',
  helper: 'Helper',
  phone: 'Phone',
  period: 'Period',
  daysSection: 'Days worked',
  paymentsSection: 'Payments and advances',
  date: 'Date',
  hours: 'Hours',
  overtime: 'Overtime',
  totalHours: 'Total hours',
  rate: 'Rate',
  amount: 'Amount',
  payment: 'Payment',
  upi: 'UPI',
  reason: 'Notes',
  total: 'Total',
  previousBalance: 'Previous balance',
  earned: 'Earned',
  paid: 'Paid',
  balanceNow: 'Balance now',
  balanceText: (p) => p > 0
      ? 'To pay ${Money.format(p)}'
      : p < 0
      ? 'Advance ${Money.format(-p)}'
      : 'Settled',
  preparedText: (d) => 'Prepared on $d',
);

/// Draws a helper's slip for a date range as an A4 PDF.
Future<Uint8List> buildHelperSlipPdf(
  HelperSlipData data,
  HelperSlipLabels l, {
  required Uint8List regular,
  required Uint8List bold,
  Uint8List? logo,
}) async {
  final baseFont = pw.Font.ttf(ByteData.sublistView(regular));
  final boldFont = pw.Font.ttf(ByteData.sublistView(bold));
  final logoImage = logo == null ? null : pw.MemoryImage(logo);

  const right = pw.Alignment.centerRight;
  const left = pw.Alignment.centerLeft;

  pw.Document buildDoc(ShapedTextCache cache) {
    final doc = pw.Document(
      title: data.fileName,
      author: data.shop.name,
      theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
    );

    pw.Widget header() => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pdfShopHeader(
          cache,
          data.shop,
          l.phone,
          logo: logoImage,
          rightSide: [
            cache.text(l.title, fontSize: 16, bold: true),
            cache.text(
              '${Dates.display(data.from)} – ${Dates.display(data.to)}',
              fontSize: 11,
              bold: true,
              color: pdfMaroon,
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Divider(color: pdfMaroon, thickness: 1.5),
        pw.SizedBox(height: 4),
        cache.text(l.helper, fontSize: 9, color: pdfGrey),
        cache.text(data.helperName, fontSize: 14, bold: true, maxWidth: 280),
        if (data.helperPhone.isNotEmpty)
          cache.text('${l.phone}: ${data.helperPhone}', fontSize: 10, maxWidth: 280),
        pw.SizedBox(height: 12),
      ],
    );

    final widgets = <pw.Widget>[];

    if (data.days.isNotEmpty) {
      widgets.add(pdfSection(cache, l.daysSection));
      widgets.add(
        pdfTable(
          cache,
          headers: [l.date, l.hours, l.overtime, l.totalHours, l.rate, l.amount],
          rows: [
            for (final d in data.days)
              [
                Dates.display(d.date),
                Hours.format(d.hours),
                d.overtimeHours == 0 ? '' : Hours.format(d.overtimeHours),
                Hours.format(d.totalHours),
                Money.format(d.ratePaise),
                Money.format(d.earnedPaise),
              ],
          ],
          footer: [
            l.total,
            '',
            '',
            Hours.format(data.totalHours),
            '',
            Money.format(data.earnedPaise),
          ],
          align: {0: left, 1: right, 2: right, 3: right, 4: right, 5: right},
          widths: {0: const pw.FlexColumnWidth(2)},
        ),
      );
    }

    if (data.payments.isNotEmpty) {
      widgets.add(pdfSection(cache, l.paymentsSection));
      widgets.add(
        pdfTable(
          cache,
          headers: [l.date, '', l.reason, l.amount],
          rows: [
            for (final p in data.payments)
              [
                Dates.display(p.date),
                p.mode.name == 'upi' ? '${l.payment} • ${l.upi}' : l.payment,
                p.notes,
                pdfSignedMoney(-p.amountPaise),
              ],
          ],
          align: {0: left, 1: left, 2: left, 3: right},
          widths: {2: const pw.FlexColumnWidth(2.5)},
          maxWidths: const {1: 90, 2: 200},
        ),
      );
    }

    widgets.add(pw.SizedBox(height: 14));
    widgets.add(
      pdfSummaryBox([
        pdfSumRow(cache, l.previousBalance, l.balanceText(data.previousBalancePaise)),
        pdfSumRow(cache, l.earned, pdfSignedMoney(data.earnedPaise)),
        pdfSumRow(cache, l.paid, data.paidPaise == 0 ? Money.format(0) : pdfSignedMoney(-data.paidPaise)),
        pw.Divider(color: pdfMaroon, height: 10),
        pdfSumRow(cache, l.balanceNow, l.balanceText(data.balancePaise), strong: true),
      ]),
    );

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
