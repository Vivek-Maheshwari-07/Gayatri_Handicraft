import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:purse_manager/core/theme.dart';
import 'package:purse_manager/pdf/pdf_parts.dart';

void main() {
  test('theme uses Indigo & Saffron brand palette and cream page background', () {
    final theme = buildAppTheme();
    expect(theme.colorScheme.primary, const Color(0xFF2C3E7B));
    expect(theme.colorScheme.onPrimary, Colors.white);
    expect(theme.colorScheme.primaryContainer, const Color(0xFFE1E6F6));
    expect(theme.colorScheme.onPrimaryContainer, const Color(0xFF16214A));
    expect(theme.colorScheme.secondary, const Color(0xFFE38B1C));
    expect(theme.colorScheme.onSecondary, const Color(0xFF2A1A05));
    expect(theme.colorScheme.secondaryContainer, const Color(0xFFFBE8CF));
    expect(theme.colorScheme.onSecondaryContainer, const Color(0xFF4A2A05));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFFAF8F3));
    expect(theme.navigationBarTheme.backgroundColor, const Color(0xFFF1F3FA));
    expect(theme.navigationBarTheme.indicatorColor, const Color(0xFFE1E6F6));
  });

  test('balance semantic colours remain fixed', () {
    expect(BalanceColors.toPay, const Color(0xFFB3261E));
    expect(BalanceColors.advance, const Color(0xFF8A5A00));
    expect(BalanceColors.settled, const Color(0xFF2E7D32));
  });

  test('PDF brand colours match Indigo palette', () {
    expect(pdfBrand, const PdfColor.fromInt(0xFF2C3E7B));
    expect(pdfLight, const PdfColor.fromInt(0xFFEFF2FA));
    expect(pdfLine, const PdfColor.fromInt(0xFFC9CFE6));
  });
}
