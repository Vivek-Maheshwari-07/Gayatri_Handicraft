import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../data/bill.dart';
import '../../data/bill_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../pdf/bill_labels_l10n.dart';
import '../../pdf/bill_pdf.dart';

/// Shows the bill of a lot, or the slip of one day, as a PDF that can be
/// shared (WhatsApp, Drive, ...) or printed.
///
/// Give [lotId] for a lot bill, or [karigarId] and [day] for a day slip.
class BillPage extends StatefulWidget {
  const BillPage.lot({super.key, required int this.lotId})
    : karigarId = null,
      day = null;

  const BillPage.day({super.key, required int this.karigarId, required DateTime this.day})
    : lotId = null;

  final int? lotId;
  final int? karigarId;
  final DateTime? day;

  @override
  State<BillPage> createState() => _BillPageState();
}

class _BillPageState extends State<BillPage> {
  Uint8List? _pdf;
  BillData? _data;
  bool _failed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _build();
  }

  Future<void> _build() async {
    final repo = context.read<BillRepository>();
    final labels = billLabelsFrom(AppLocalizations.of(context));
    try {
      final data = widget.lotId != null
          ? await repo.forLot(widget.lotId!)
          : await repo.forDay(widget.karigarId!, widget.day!);
      if (data == null) throw StateError('Nothing to print');
      final regular = (await rootBundle.load('assets/fonts/Roboto-Regular.ttf')).buffer.asUint8List();
      final bold = (await rootBundle.load('assets/fonts/Roboto-Bold.ttf')).buffer.asUint8List();
      final logo = (await rootBundle.load('assets/logo.png')).buffer.asUint8List();
      final bytes = await buildBillPdf(data, labels, regular: regular, bold: bold, logo: logo);
      if (!mounted) return;
      setState(() {
        _data = data;
        _pdf = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final title = widget.lotId != null ? t.billPageTitle : t.slipPageTitle;
    final pdf = _pdf;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _failed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(t.billCreateFailed, textAlign: TextAlign.center),
              ),
            )
          : pdf == null
          ? const Center(child: CircularProgressIndicator())
          : PdfPreview(
              build: (_) => pdf,
              pdfFileName: _data!.fileName,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              actionBarTheme: PdfActionBarTheme(
                backgroundColor: Theme.of(context).colorScheme.primary,
                iconColor: Colors.white,
              ),
              pdfPreviewPageDecoration: const BoxDecoration(color: Colors.white),
            ),
    );
  }
}
