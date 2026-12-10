import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Renders Gujarati strings to 3x PNG images using Flutter's HarfBuzz shaper,
/// while keeping pure Latin/number strings as real PDF text.
///
/// Used in a two-pass PDF build: pass 1 records every Gujarati string via
/// [text], then [renderPending] rasterizes them, then pass 2 embeds the PNGs.
class ShapedTextCache {
  static const double scale = 3.0;

  final Map<ShapedTextKey, ShapedGlyph> _entries = {};
  final Set<ShapedTextKey> _pending = {};

  bool get hasPending => _pending.isNotEmpty;
  int get entryCount => _entries.length;

  /// True when [s] contains any Gujarati Unicode code point (U+0A80..U+0AFF).
  static bool hasGujarati(String s) {
    for (var i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      if (code >= 0x0A80 && code <= 0x0AFF) return true;
    }
    return false;
  }

  /// Returns a [pw.Text] for pure Latin strings, or a [pw.Image] from the
  /// shaped PNG cache for strings containing Gujarati.
  pw.Widget text(
    String s, {
    double fontSize = 10,
    bool bold = false,
    PdfColor? color,
    double? maxWidth,
    TextAlign align = TextAlign.left,
  }) {
    if (!hasGujarati(s)) {
      return pw.Text(
        s,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
        textAlign: switch (align) {
          TextAlign.right => pw.TextAlign.right,
          TextAlign.center => pw.TextAlign.center,
          _ => pw.TextAlign.left,
        },
      );
    }

    final resolvedColor = color ?? PdfColors.black;
    final key = ShapedTextKey(
      text: s,
      fontSize: fontSize,
      bold: bold,
      colorValue: _argb(resolvedColor),
      maxWidth: maxWidth,
      align: align,
    );

    final cached = _entries[key];
    if (cached != null) {
      return pw.Image(
        pw.MemoryImage(cached.pngBytes),
        width: cached.logicalWidth,
        height: cached.logicalHeight,
      );
    }

    _pending.add(key);
    return pw.SizedBox(width: 1, height: fontSize);
  }

  /// Rasterizes all recorded Gujarati strings that are not yet cached.
  Future<void> renderPending() async {
    if (_pending.isEmpty) return;
    final toRender = _pending.where((k) => !_entries.containsKey(k)).toList();
    _pending.clear();
    for (final key in toRender) {
      _entries[key] = await _render(key);
    }
  }

  Future<ShapedGlyph> _render(ShapedTextKey key) async {
    final painter = TextPainter(
      text: TextSpan(
        text: key.text,
        style: TextStyle(
          fontFamily: 'NotoSansGujarati',
          fontFamilyFallback: const ['Roboto'],
          fontSize: key.fontSize,
          fontWeight: key.bold ? FontWeight.bold : FontWeight.normal,
          color: Color(key.colorValue),
          height: 1.25,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: key.align,
      maxLines: null,
    );
    painter.layout(maxWidth: key.maxWidth ?? double.infinity);

    final logicalW = painter.width < 1.0 ? 1.0 : painter.width;
    final logicalH = painter.height < 1.0 ? 1.0 : painter.height;
    final pxW = (logicalW * scale).ceil();
    final pxH = (logicalH * scale).ceil();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale, scale);
    painter.paint(canvas, Offset.zero);
    final picture = recorder.endRecording();
    final image = await picture.toImage(pxW, pxH);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    painter.dispose();

    return ShapedGlyph(
      pngBytes: byteData!.buffer.asUint8List(),
      logicalWidth: logicalW,
      logicalHeight: logicalH,
    );
  }

  static int _argb(PdfColor c) =>
      (((c.alpha * 255).round() & 0xff) << 24) |
      (((c.red * 255).round() & 0xff) << 16) |
      (((c.green * 255).round() & 0xff) << 8) |
      ((c.blue * 255).round() & 0xff);
}

class ShapedTextKey {
  const ShapedTextKey({
    required this.text,
    required this.fontSize,
    required this.bold,
    required this.colorValue,
    required this.maxWidth,
    required this.align,
  });

  final String text;
  final double fontSize;
  final bool bold;
  final int colorValue;
  final double? maxWidth;
  final TextAlign align;

  @override
  bool operator ==(Object other) =>
      other is ShapedTextKey &&
      other.text == text &&
      other.fontSize == fontSize &&
      other.bold == bold &&
      other.colorValue == colorValue &&
      other.maxWidth == maxWidth &&
      other.align == align;

  @override
  int get hashCode => Object.hash(text, fontSize, bold, colorValue, maxWidth, align);
}

class ShapedGlyph {
  const ShapedGlyph({
    required this.pngBytes,
    required this.logicalWidth,
    required this.logicalHeight,
  });

  final Uint8List pngBytes;
  final double logicalWidth;
  final double logicalHeight;
}
