import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../../state/karigar_store.dart';
import '../../state/ledger_store.dart';
import '../../state/lot_store.dart';
import '../bill/bill_page.dart';
import '../lot/lot_detail_page.dart';
import '../widgets/balance_chip.dart';
import 'adjustment_form_page.dart';
import 'payment_form_page.dart';

/// The whole account of one karigar: what she earned, what was paid, penalties
/// and bonuses, with the balance after every line (newest first).
class KhataPage extends StatefulWidget {
  const KhataPage({super.key, required this.karigarId});

  final int karigarId;

  @override
  State<KhataPage> createState() => _KhataPageState();
}

class _KhataPageState extends State<KhataPage> {
  List<LedgerEntry> _entries = const [];
  bool _loaded = false;
  String _seen = '';

  Future<void> _reload() async {
    final entries = await context.read<LedgerStore>().ledger(widget.karigarId);
    if (!mounted) return;
    setState(() {
      // Newest line first.
      _entries = entries.reversed.toList();
      _loaded = true;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload when payments, penalties, lots or receipts change.
    final key = '${context.watch<LedgerStore>().version}-${context.watch<LotStore>().version}';
    if (key != _seen) {
      _seen = key;
      _reload();
    }
  }

  Future<void> _open(LedgerEntry e) async {
    final navigator = Navigator.of(context);
    final ledger = context.read<LedgerStore>();
    switch (e.kind) {
      case LedgerKind.earned:
        if (e.lotId != null) {
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => LotDetailPage(lotId: e.lotId!, karigarId: widget.karigarId),
            ),
          );
        }
      case LedgerKind.payment:
        final payment = await ledger.getPayment(e.sourceId);
        if (payment == null) return;
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => PaymentFormPage(karigarId: widget.karigarId, payment: payment),
          ),
        );
      case LedgerKind.penalty || LedgerKind.bonus:
        final adjustment = await ledger.getAdjustment(e.sourceId);
        if (adjustment == null) return;
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => AdjustmentFormPage(karigarId: widget.karigarId, adjustment: adjustment),
          ),
        );
    }
  }

  Future<void> _pickSlipDay() async {
    final navigator = Navigator.of(context);
    final picked = await showDatePicker(
      context: context,
      initialDate: Dates.today(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: AppLocalizations.of(context).slipPickDate,
    );
    if (picked == null) return;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => BillPage.day(
          karigarId: widget.karigarId,
          day: DateTime(picked.year, picked.month, picked.day),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final summary = context.watch<KarigarStore>().byId(widget.karigarId);
    final name = summary?.karigar.name ?? '';

    var earned = 0, paid = 0, adjust = 0;
    for (final e in _entries) {
      switch (e.kind) {
        case LedgerKind.earned:
          earned += e.signedPaise;
        case LedgerKind.payment:
          paid -= e.signedPaise;
        case LedgerKind.penalty || LedgerKind.bonus:
          adjust += e.signedPaise;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${t.khataTitle} • $name'),
        actions: [
          IconButton(
            tooltip: t.daySlip,
            icon: const Icon(Icons.today_outlined),
            onPressed: _pickSlipDay,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'khata-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => PaymentFormPage(karigarId: widget.karigarId)),
        ),
        icon: const Icon(Icons.payments_outlined),
        label: Text(t.addPayment),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BalanceChip(balancePaise: summary?.balancePaise ?? 0, large: true),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _Stat(label: t.statEarned, value: Money.format(earned)),
                            _Stat(label: t.statPaid, value: Money.format(paid)),
                            _Stat(label: t.statAdjust, value: _signed(adjust)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      t.khataEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                else
                  for (final e in _entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _EntryTile(entry: e, onTap: () => _open(e)),
                    ),
              ],
            ),
    );
  }

  static String _signed(int paise) {
    if (paise > 0) return '+${Money.format(paise)}';
    if (paise < 0) return '−${Money.format(-paise)}';
    return Money.format(0);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.onTap});

  final LedgerEntry entry;
  final VoidCallback onTap;

  static const Color _up = Color(0xFF2E7D32);
  static const Color _down = Color(0xFFB3261E);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final e = entry;

    final (icon, title) = switch (e.kind) {
      LedgerKind.earned => (Icons.inventory_2_outlined, t.ledgerEarned(e.billNo ?? '', e.goodQty)),
      LedgerKind.payment => (
        Icons.payments_outlined,
        e.mode == PaymentMode.upi ? '${t.ledgerPayment} • ${t.modeUpi}' : '${t.ledgerPayment} • ${t.modeCash}',
      ),
      LedgerKind.penalty => (Icons.remove_circle_outline, t.ledgerPenalty),
      LedgerKind.bonus => (Icons.add_circle_outline, t.ledgerBonus),
    };

    final subtitle = [
      Dates.display(e.date),
      if (e.kind != LedgerKind.earned && e.billNo != null) t.ledgerForBill(e.billNo!),
      if (e.text.isNotEmpty) e.text,
    ].join('  •  ');

    final up = e.signedPaise > 0;
    final amount = '${up ? '+' : '−'}${Money.format(e.signedPaise.abs())}';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: (up ? _up : _down).withValues(alpha: 0.12),
                child: Icon(icon, color: up ? _up : _down),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amount,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: up ? _up : _down,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    balanceLabel(t, e.balanceAfter),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
