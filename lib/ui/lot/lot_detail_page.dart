import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/lot.dart';
import '../../data/receipt.dart';
import '../../l10n/app_localizations.dart';
import '../../state/lot_store.dart';
import '../bill/bill_page.dart';
import 'item_labels.dart';
import 'lot_form_page.dart';
import 'receipt_form_page.dart';

/// One lot (one bill): details, items and how many pieces are pending.
class LotDetailPage extends StatefulWidget {
  const LotDetailPage({super.key, required this.lotId, required this.karigarId});

  final int lotId;
  final int karigarId;

  @override
  State<LotDetailPage> createState() => _LotDetailPageState();
}

class _LotDetailPageState extends State<LotDetailPage> {
  Lot? _lot;
  List<Receipt> _receipts = const [];
  bool _loaded = false;
  int _seenVersion = -1;

  Future<void> _reload() async {
    final store = context.read<LotStore>();
    final lot = await store.getLot(widget.lotId);
    final receipts = await store.receiptsFor(widget.lotId);
    if (!mounted) return;
    setState(() {
      _lot = lot;
      _receipts = receipts;
      _loaded = true;
    });
  }

  void _openReceipt(Lot lot, [Receipt? receipt]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptFormPage(lot: lot, receipt: receipt),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload whenever something about lots changed.
    final version = context.watch<LotStore>().version;
    if (version != _seenVersion) {
      _seenVersion = version;
      _reload();
    }
  }

  Future<void> _confirmDelete(Lot lot) async {
    final t = AppLocalizations.of(context);
    final store = context.read<LotStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.deleteLotTitle),
        content: Text(t.deleteLotBody(lot.billNo)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await store.delete(lot);
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lot = _lot;

    if (lot == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _loaded ? const SizedBox.shrink() : const Center(child: CircularProgressIndicator()),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final late = lot.isLate(Dates.today());

    return Scaffold(
      appBar: AppBar(
        title: Text(t.lotBillTitle(lot.billNo)),
        actions: [
          IconButton(
            tooltip: t.viewBillPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => BillPage.lot(lotId: lot.id!)),
            ),
          ),
          IconButton(
            tooltip: t.edit,
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LotFormPage(karigarId: lot.karigarId, lot: lot),
              ),
            ),
          ),
          IconButton(
            tooltip: t.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(lot),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(context, t.lotIssueDate, Dates.display(lot.issueDate)),
                  _line(
                    context,
                    t.lotDueDate,
                    lot.dueDate == null ? t.lotDueDateNone : Dates.display(lot.dueDate!),
                    valueColor: late ? scheme.error : null,
                    suffix: late ? t.lotLate : null,
                  ),
                  if (lot.rawMaterialPaise > 0)
                    _line(context, t.rawMaterial, Money.format(lot.rawMaterialPaise)),
                  const Divider(height: 24),
                  _line(context, t.orderValue, Money.format(lot.orderValuePaise)),
                  _line(context, t.earnedSoFar, Money.format(lot.earnedPaise)),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _count(context, t.given, lot.issued),
                      _count(context, t.good, lot.good),
                      _count(context, t.repair, lot.repair),
                      _count(context, t.waste, lot.waste),
                      _count(context, t.pending, lot.pending, highlight: lot.pending > 0),
                    ],
                  ),
                  if (lot.notes.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text(lot.notes),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(t.itemsTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final item in lot.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ItemTile(item: item),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(t.receiptsTitle, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (lot.pending > 0)
                FilledButton.tonalIcon(
                  // The theme makes buttons full width; this one sits in a Row.
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => _openReceipt(lot),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(t.receivePieces),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_receipts.isEmpty)
            Text(
              t.noReceiptsYet,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.outline),
            )
          else
            for (final receipt in _receipts)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReceiptTile(
                  receipt: receipt,
                  onTap: () => _openReceipt(lot, receipt),
                ),
              ),
        ],
      ),
    );
  }

  Widget _line(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
    String? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            suffix == null ? value : '$value  ($suffix)',
            style: TextStyle(fontWeight: FontWeight.w600, color: valueColor),
          ),
        ],
      ),
    );
  }

  Widget _count(BuildContext context, String label, int value, {bool highlight = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: highlight ? scheme.primary : null,
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile({required this.receipt, required this.onTap});

  final Receipt receipt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.receivedOn(Dates.display(receipt.date)),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    Money.format(receipt.earnedPaise),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final line in receipt.lines)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '${line.itemTitle}:  ${t.good} ${line.goodQty}   '
                    '${t.repair} ${line.repairQty}   ${t.waste} ${line.wasteQty}'
                    '${line.defectReason.isEmpty ? '' : '  (${line.defectReason})'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (receipt.notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    receipt.notes,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.outline),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item});

  final LotItem item;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              itemTitle(item),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              categoryLabel(t, item.category),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
            const SizedBox(height: 8),
            Text('${item.qtyIssued} × ${Money.format(item.ratePaise)} = ${Money.format(item.orderValuePaise)}'),
            const SizedBox(height: 4),
            Text(
              '${t.good} ${item.goodQty}   ${t.repair} ${item.repairQty}   '
              '${t.waste} ${item.wasteQty}   ${t.pending} ${item.pendingQty}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
