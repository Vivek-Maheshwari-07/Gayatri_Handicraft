import 'package:flutter/painting.dart' show TextAlign;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/money.dart';
import '../data/bill.dart';
import 'shaped_text.dart';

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

TextAlign _textAlignFor(pw.Alignment alignment) {
  if (alignment == pw.Alignment.centerRight || alignment == pw.Alignment.topRight || alignment == pw.Alignment.bottomRight) {
    return TextAlign.right;
  }
  if (alignment == pw.Alignment.center) return TextAlign.center;
  return TextAlign.left;
}

/// Logo, shop name, address and phone on the left, [rightSide] on the right.
pw.Widget pdfShopHeader(
  ShapedTextCache cache,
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
            cache.text(shop.name, fontSize: 20, bold: true, color: pdfMaroon, maxWidth: 280),
            if (shop.address.isNotEmpty) cache.text(shop.address, fontSize: 10, maxWidth: 280),
            if (shop.phone.isNotEmpty)
              cache.text('$phoneLabel: ${shop.phone}', fontSize: 10, maxWidth: 280),
          ],
        ),
      ),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: rightSide),
    ],
  );
}

pw.Widget pdfSection(ShapedTextCache cache, String title) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
  child: cache.text(title, fontSize: 12, bold: true, color: pdfMaroon),
);

/// A table with a maroon header and light zebra rows. [footer] is an optional
/// totals row.
pw.Widget pdfTable(
  ShapedTextCache cache, {
  required List<String> headers,
  required List<List<String>> rows,
  required Map<int, pw.Alignment> align,
  Map<int, pw.TableColumnWidth>? widths,
  Map<int, double>? maxWidths,
  List<String>? footer,
}) {
  final all = [...rows, ?footer];
  const pad = pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4);

  return pw.Table(
    columnWidths: widths,
    defaultColumnWidth: const pw.FlexColumnWidth(),
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: pdfLine, width: 0.5),
      bottom: pw.BorderSide(color: pdfLine, width: 0.5),
    ),
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: pdfMaroon),
        children: [
          for (var c = 0; c < headers.length; c++)
            pw.Container(
              alignment: align[c] ?? pw.Alignment.centerLeft,
              padding: pad,
              child: cache.text(
                headers[c],
                fontSize: 9,
                bold: true,
                color: PdfColors.white,
                maxWidth: maxWidths?[c],
                align: _textAlignFor(align[c] ?? pw.Alignment.centerLeft),
              ),
            ),
        ],
      ),
      for (var r = 0; r < all.length; r++)
        pw.TableRow(
          decoration: r.isOdd ? const pw.BoxDecoration(color: pdfLight) : null,
          children: [
            for (var c = 0; c < headers.length; c++)
              pw.Container(
                alignment: align[c] ?? pw.Alignment.centerLeft,
                padding: pad,
                child: cache.text(
                  c < all[r].length ? all[r][c] : '',
                  fontSize: 9,
                  maxWidth: maxWidths?[c],
                  align: _textAlignFor(align[c] ?? pw.Alignment.centerLeft),
                ),
              ),
          ],
        ),
    ],
  );
}

pw.Widget pdfKeyValue(ShapedTextCache cache, String key, String value) => pw.Row(
  mainAxisSize: pw.MainAxisSize.min,
  children: [
    cache.text(key, fontSize: 10, color: pdfGrey),
    cache.text(value, fontSize: 10, bold: true),
  ],
);

pw.Widget pdfSumRow(
  ShapedTextCache cache,
  String label,
  String value, {
  bool strong = false,
}) {
  final size = strong ? 12.0 : 10.0;
  final color = strong ? pdfMaroon : null;
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        cache.text(label, fontSize: size, bold: strong, color: color),
        cache.text(value, fontSize: size, bold: strong, color: color, align: TextAlign.right),
      ],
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
pw.Widget pdfFooter(ShapedTextCache cache, pw.Context context, String prepared) => pw.Row(
  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  children: [
    cache.text(prepared, fontSize: 8, color: pdfGrey),
    pw.Text(
      '${context.pageNumber} / ${context.pagesCount}',
      style: const pw.TextStyle(fontSize: 8, color: pdfGrey),
    ),
  ],
);
