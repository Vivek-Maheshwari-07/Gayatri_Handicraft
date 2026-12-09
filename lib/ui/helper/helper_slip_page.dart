import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/helper.dart';
import '../../data/helper_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../pdf/helper_slip_pdf.dart';

/// A helper's slip for a date range as a PDF that can be shared or printed.
class HelperSlipPage extends StatefulWidget {
  const HelperSlipPage({super.key, required this.helperId, required this.from, required this.to});

  final int helperId;
  final DateTime from;
  final DateTime to;

  @override
  State<HelperSlipPage> createState() => _HelperSlipPageState();
}

class _HelperSlipPageState extends State<HelperSlipPage> {
  Uint8List? _pdf;
  HelperSlipData? _data;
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
    final repo = context.read<HelperRepository>();
    final t = AppLocalizations.of(context);
    final labels = HelperSlipLabels(
      title: t.slipHelperDoc,
      helper: t.helperSlipTitle,
      phone: t.billPhone,
      period: t.slipPeriod,
      daysSection: t.slipDays,
      paymentsSection: t.slipPayments,
      date: t.billColDate,
      hours: t.slipColHours,
      overtime: t.slipColOvertime,
      totalHours: t.slipColTotalHours,
      rate: t.billColRate,
      amount: t.billColAmount,
      payment: t.ledgerPayment,
      upi: t.modeUpi,
      reason: t.fieldNotes,
      total: t.billTotal,
      previousBalance: t.billPrevious,
      earned: t.statEarned,
      paid: t.statPaid,
      balanceNow: t.billBalanceNow,
      balanceText: (paise) {
        if (paise > 0) return t.balanceToPay(Money.format(paise));
        if (paise < 0) return t.balanceAdvance(Money.format(-paise));
        return t.balanceSettled;
      },
      preparedText: t.billPrepared,
    );
    try {
      final data = await repo.slip(widget.helperId, widget.from, widget.to);
      if (data == null) throw StateError('No helper');
      final regular = (await rootBundle.load('assets/fonts/Roboto-Regular.ttf')).buffer.asUint8List();
      final bold = (await rootBundle.load('assets/fonts/Roboto-Bold.ttf')).buffer.asUint8List();
      final logo = (await rootBundle.load('assets/logo.png')).buffer.asUint8List();
      final bytes = await buildHelperSlipPdf(data, labels, regular: regular, bold: bold, logo: logo);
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
    final pdf = _pdf;

    return Scaffold(
      appBar: AppBar(title: Text(t.helperSlipTitle)),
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
