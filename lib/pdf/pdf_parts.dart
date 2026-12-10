import 'package:flutter/painting.dart' show TextAlign;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/money.dart';
import '../data/bill.dart';
import 'shaped_text.dart';

/// Pieces shared by the bill and the helper slip so they look the same.
const PdfColor pdfBrand = PdfColor.fromInt(0xFF2C3E7B);
const PdfColor pdfLight = PdfColor.fromInt(0xFFEFF2FA);
const PdfColor pdfGrey = PdfColor.fromInt(0xFF6B6B6B);
const PdfColor pdfLine = PdfColor.fromInt(0xFFC9CFE6);
const PdfColor pdfRed = PdfColor.fromInt(0xFFB3261E);

/// A5 portrait page with a 1.2 pt indigo outer frame on every page.
pw.PageTheme pdfPaperPageTheme(pw.Font base, pw.Font bold) => pw.PageTheme(
  pageFormat: PdfPageFormat.a5,
  margin: const pw.EdgeInsets.all(20),
  theme: pw.ThemeData.withFont(base: base, bold: bold),
  buildBackground: (_) => pw.FullPage(
    ignoreMargins: true,
    child: pw.Padding(
      padding: const pw.EdgeInsets.all(14),
      child: pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: pdfBrand, width: 1.2),
        ),
      ),
    ),
  ),
);

/// Paper-bill header block (steps 1-4): phones/email top-right, uppercase
/// English shop name, solid indigo box with Gujarati shop name, tagline, address.
pw.Widget pdfPaperHeader(
  ShapedTextCache cache,
  ShopInfo shop,
  String mobileLabel,
) {
  final phones = [
    if (shop.phone.isNotEmpty) shop.phone,
    if (shop.phone2.isNotEmpty) shop.phone2,
  ];
  final hasContact = phones.isNotEmpty || shop.email.isNotEmpty;
  return pw.Padding(
    padding: const pw.EdgeInsets.fromLTRB(6, 4, 6, 6),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (hasContact)
          pw.Align(
            alignment: pw.Alignment.topRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                if (phones.isNotEmpty)
                  cache.text('$mobileLabel ${phones.join(', ')}', fontSize: 7.5, color: pdfBrand),
                if (shop.email.isNotEmpty)
                  cache.text('Email : ${shop.email}', fontSize: 7.5, color: pdfBrand, maxWidth: 240, align: TextAlign.right),
              ],
            ),
          ),
        pw.SizedBox(height: 2),
        pw.Center(
          child: cache.text(
            shop.name.toUpperCase(),
            fontSize: 16,
            bold: true,
            color: pdfBrand,
            maxWidth: 350,
            align: TextAlign.center,
          ),
        ),
        if (shop.gujaratiName.trim().isNotEmpty) ...[
          pw.SizedBox(height: 3),
          pw.Center(
            child: pw.Container(
              color: pdfBrand,
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: cache.text(
                shop.gujaratiName.trim(),
                fontSize: 15,
                bold: true,
                color: PdfColors.white,
                maxWidth: 330,
                align: TextAlign.center,
              ),
            ),
          ),
        ],
        if (shop.tagline.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Center(
            child: cache.text(
              shop.tagline,
              fontSize: 8.5,
              color: pdfBrand,
              maxWidth: 350,
              align: TextAlign.center,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Center(child: pw.Container(width: 220, height: 0.5, color: pdfBrand)),
        ],
        if (shop.address.isNotEmpty) ...[
          pw.SizedBox(height: 2),
          pw.Center(
            child: cache.text(
              shop.address,
              fontSize: 8,
              color: pdfBrand,
              maxWidth: 350,
              align: TextAlign.center,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Paper-bill number/date row and dotted-leader name row (step 5).
pw.Widget pdfPaperMeta(
  ShapedTextCache cache, {
  required String noLabel,
  required String noValue,
  required bool noIsRed,
  required String dateLabel,
  required String dateValue,
  required String nameLabel,
  required String nameValue,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Container(height: 0.8, color: pdfBrand),
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                cache.text(noLabel, fontSize: 9, color: pdfBrand),
                if (noValue.isNotEmpty) ...[
                  pw.SizedBox(width: 5),
                  cache.text(
                    noValue,
                    fontSize: noIsRed ? 14 : 10,
                    bold: true,
                    color: noIsRed ? pdfRed : pdfBrand,
                  ),
                ],
              ],
            ),
            pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                cache.text(dateLabel, fontSize: 9, color: pdfBrand),
                pw.SizedBox(width: 4),
                cache.text(dateValue, fontSize: 9.5, bold: true, color: pdfBrand),
              ],
            ),
          ],
        ),
      ),
      pw.Container(height: 0.6, color: pdfBrand),
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            cache.text(nameLabel, fontSize: 9, color: pdfBrand),
            pw.SizedBox(width: 6),
            cache.text(nameValue, fontSize: 10, bold: true, maxWidth: 250),
            pw.SizedBox(width: 4),
            pw.Expanded(
              child: pw.Text(
                ' .' * 60,
                maxLines: 1,
                overflow: pw.TextOverflow.clip,
                style: const pw.TextStyle(fontSize: 8.5, color: pdfBrand),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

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
            cache.text(shop.name, fontSize: 20, bold: true, color: pdfBrand, maxWidth: 280),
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
  child: cache.text(title, fontSize: 12, bold: true, color: pdfBrand),
);

/// A table with a brand-coloured header and light zebra rows. [footer] is an optional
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
  const pad = pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3.5);

  return pw.Table(
    columnWidths: widths,
    defaultColumnWidth: const pw.FlexColumnWidth(),
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: pdfLine, width: 0.5),
      bottom: pw.BorderSide(color: pdfLine, width: 0.5),
    ),
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: pdfBrand),
        children: [
          for (var c = 0; c < headers.length; c++)
            pw.Container(
              alignment: align[c] ?? pw.Alignment.centerLeft,
              padding: pad,
              child: cache.text(
                headers[c],
                fontSize: 8,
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
                  fontSize: 8,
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
  final color = strong ? pdfBrand : null;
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
    width: 230,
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
