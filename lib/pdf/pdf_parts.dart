import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/money.dart';
import '../data/bill.dart';

/// Pieces shared by the bill and the helper slip so they look the same.
const PdfColor pdfMaroon = PdfColor.fromInt(0xFF9A2A2A);
const PdfColor pdfLight = PdfColor.fromInt(0xFFF6E9E9);
const PdfColor pdfGrey = PdfColor.fromInt(0xFF6B6B6B);
const PdfColor pdfLine = PdfColor.fromInt(0xFFD6C4C4);

/// "+₹100", "−₹100" or "₹0".
String pdfSignedMoney(int paise) {
  if (paise > 0) return '+${Money.format(paise)}';
  if (paise < 0) return '−${Money.format(-paise)}';
  return Money.format(0);
}

/// Logo, shop name, address and phone on the left, [rightSide] on the right.
pw.Widget pdfShopHeader(
  ShopInfo shop,
  String phoneLabel, {
  pw.ImageProvider? logo,
  required List<pw.Widget> rightSide,
}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      if (logo != null) ...[
        pw.SizedBox(width: 56, height: 56, child: pw.Image(logo)),
        pw.SizedBox(width: 12),
      ],
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              shop.name,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: pdfMaroon),
            ),
            if (shop.address.isNotEmpty) pw.Text(shop.address, style: const pw.TextStyle(fontSize: 10)),
            if (shop.phone.isNotEmpty)
              pw.Text('$phoneLabel: ${shop.phone}', style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
      ),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: rightSide),
    ],
  );
}

pw.Widget pdfSection(String title) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
  child: pw.Text(
    title,
    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: pdfMaroon),
  ),
);

/// A table with a maroon header and light zebra rows. [footer] is an optional
/// totals row.
pw.Widget pdfTable({
  required List<String> headers,
  required List<List<String>> rows,
  required Map<int, pw.Alignment> align,
  Map<int, pw.TableColumnWidth>? widths,
  List<String>? footer,
}) {
  final all = [...rows, ?footer];
  return pw.TableHelper.fromTextArray(
    headers: headers,
    data: all,
    headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
    headerDecoration: const pw.BoxDecoration(color: pdfMaroon),
    cellStyle: const pw.TextStyle(fontSize: 9),
    cellAlignments: align,
    columnWidths: widths,
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: pdfLine, width: 0.5),
      bottom: pw.BorderSide(color: pdfLine, width: 0.5),
    ),
    oddRowDecoration: const pw.BoxDecoration(color: pdfLight),
  );
}

pw.Widget pdfKeyValue(String key, String value) => pw.Row(
  mainAxisSize: pw.MainAxisSize.min,
  children: [
    pw.Text(key, style: const pw.TextStyle(fontSize: 10, color: pdfGrey)),
    pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
  ],
);

pw.Widget pdfSumRow(String label, String value, {bool strong = false}) {
  final style = pw.TextStyle(
    fontSize: strong ? 12 : 10,
    fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: strong ? pdfMaroon : null,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [pw.Text(label, style: style), pw.Text(value, style: style)],
    ),
  );
}

/// The boxed money summary on the right of the page.
pw.Widget pdfSummaryBox(List<pw.Widget> rows) => pw.Align(
  alignment: pw.Alignment.centerRight,
  child: pw.Container(
    width: 270,
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color: pdfLight,
      border: pw.Border.all(color: pdfLine),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(children: rows),
  ),
);

/// Footer with "Prepared on ..." and the page number.
pw.Widget pdfFooter(pw.Context context, String prepared) => pw.Row(
  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  children: [
    pw.Text(prepared, style: const pw.TextStyle(fontSize: 8, color: pdfGrey)),
    pw.Text(
      '${context.pageNumber} / ${context.pagesCount}',
      style: const pw.TextStyle(fontSize: 8, color: pdfGrey),
    ),
  ],
);
