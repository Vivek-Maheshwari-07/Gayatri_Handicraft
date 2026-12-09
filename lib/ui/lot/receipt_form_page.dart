import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/lot.dart';
import '../../data/receipt.dart';
import '../../data/receipt_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../state/lot_store.dart';
import 'item_labels.dart';

/// Pieces coming back from the karigar: good, repair and waste per item.
/// Pass [receipt] to change or delete an earlier receipt.
class ReceiptFormPage extends StatefulWidget {
  const ReceiptFormPage({super.key, required this.lot, this.receipt});

  final Lot lot;
  final Receipt? receipt;

  @override
  State<ReceiptFormPage> createState() => _ReceiptFormPageState();
}

/// Controllers and limits for one item while the form is open.
class _LineDraft {
  _LineDraft({required this.item, required this.pendingBefore, ReceiptLine? line})
    : good = TextEditingController(text: _text(line?.goodQty)),
      repair = TextEditingController(text: _text(line?.repairQty)),
      waste = TextEditingController(text: _text(line?.wasteQty)),
      reason = TextEditingController(text: line?.defectReason ?? '');

  static String _text(int? n) => (n == null || n == 0) ? '' : '$n';

  final LotItem item;

  /// Pieces of this item that were still to come before this receipt.
  final int pendingBefore;

  final TextEditingController good;
  final TextEditingController repair;
  final TextEditingController waste;
  final TextEditingController reason;

  int get goodQty => int.tryParse(good.text.trim()) ?? 0;
  int get repairQty => int.tryParse(repair.text.trim()) ?? 0;
  int get wasteQty => int.tryParse(waste.text.trim()) ?? 0;
  int get arrived => goodQty + repairQty + wasteQty;
  bool get needsReason => repairQty + wasteQty > 0;

  List<TextEditingController> get controllers => [good, repair, waste, reason];

  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
  }
}

class _ReceiptFormPageState extends State<ReceiptFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  final List<_LineDraft> _drafts = [];
  late DateTime _date;
  bool _saving = false;

  bool get _editing => widget.receipt != null;

  @override
  void initState() {
    super.initState();
    final receipt = widget.receipt;
    _date = receipt?.date ?? Dates.today();
    _notes.text = receipt?.notes ?? '';

    for (final item in widget.lot.items) {
      ReceiptLine? line;
      for (final l in receipt?.lines ?? const <ReceiptLine>[]) {
        if (l.lotItemId == item.id) line = l;
      }
      // Pending before this receipt: when editing, give back what this
      // receipt itself had already taken.
      final pendingBefore = item.pendingQty + (line == null ? 0 : line.goodQty + line.wasteQty);
      if (pendingBefore > 0 || line != null) {
        _drafts.add(_LineDraft(item: item, pendingBefore: pendingBefore, line: line));
      }
    }
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _notes.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  int get _earnedPaise =>
      _drafts.fold(0, (sum, d) => sum + d.goodQty * d.item.ratePaise);

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final store = context.read<LotStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (!_formKey.currentState!.validate()) return;
    if (_drafts.every((d) => d.arrived == 0)) {
      messenger.showSnackBar(SnackBar(content: Text(t.enterAtLeastOnePiece)));
      return;
    }

    final receipt = Receipt(
      id: widget.receipt?.id,
      lotId: widget.lot.id!,
      date: _date,
      notes: _notes.text,
      lines: [
        for (final d in _drafts)
          ReceiptLine(
            id: null,
            lotItemId: d.item.id!,
            goodQty: d.goodQty,
            repairQty: d.repairQty,
            wasteQty: d.wasteQty,
            defectReason: d.needsReason ? d.reason.text : '',
          ),
      ],
    );

    setState(() => _saving = true);
    try {
      await store.saveReceipt(receipt, karigarId: widget.lot.karigarId);
      messenger.showSnackBar(SnackBar(content: Text(t.receiptSaved)));
      navigator.pop();
    } on ReceiptException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (e.problem) {
            ReceiptProblem.noPieces => t.enterAtLeastOnePiece,
            ReceiptProblem.moreThanIssued => t.receiptErrTooMany,
            ReceiptProblem.wrongLot => t.receiptErrWrongLot,
          }),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final store = context.read<LotStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.deleteReceiptTitle),
        content: Text(t.deleteReceiptBody),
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
      await store.deleteReceipt(widget.receipt!.id!, karigarId: widget.lot.karigarId);
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? t.editReceipt : t.receivePieces),
        actions: [
          if (_editing)
            IconButton(
              tooltip: t.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: t.receiptDate,
                    suffixIcon: const Icon(Icons.calendar_today, size: 20),
                  ),
                  child: Text(Dates.display(_date)),
                ),
              ),
              const SizedBox(height: 16),
              if (_drafts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(t.allReceived, textAlign: TextAlign.center),
                ),
              for (final d in _drafts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _LineCard(draft: d),
                ),
              TextFormField(
                controller: _notes,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t.receiptNotes),
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: Listenable.merge([
                  for (final d in _drafts) ...[d.good],
                ]),
                builder: (context, _) => Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    t.receiptEarns(Money.format(_earnedPaise)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: (_saving || _drafts.isEmpty) ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(t.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LineCard extends StatefulWidget {
  const _LineCard({required this.draft});

  final _LineDraft draft;

  @override
  State<_LineCard> createState() => _LineCardState();
}

class _LineCardState extends State<_LineCard> {
  @override
  void initState() {
    super.initState();
    // Show or hide the reason field when repair or waste change.
    widget.draft.repair.addListener(_changed);
    widget.draft.waste.addListener(_changed);
  }

  @override
  void dispose() {
    widget.draft.repair.removeListener(_changed);
    widget.draft.waste.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  String? _pieces(String? value, AppLocalizations t) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final n = int.tryParse(text);
    return (n == null || n < 0) ? t.piecesInvalid : null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final d = widget.draft;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              itemTitle(d.item),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              t.pendingNow(d.pendingBefore),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.primary),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: d.good,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.good),
                    validator: (v) {
                      final bad = _pieces(v, t);
                      if (bad != null) return bad;
                      return d.arrived > d.pendingBefore ? t.piecesTooMany(d.pendingBefore) : null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: d.repair,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.repair),
                    validator: (v) => _pieces(v, t),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: d.waste,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.waste),
                    validator: (v) => _pieces(v, t),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t.receiptHelp,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
            if (d.needsReason) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: d.reason,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t.defectReason),
                validator: (v) => (v == null || v.trim().isEmpty) ? t.reasonRequired : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final reason in [
                    t.reasonStitching,
                    t.reasonWrongSize,
                    t.reasonStain,
                    t.reasonZipChain,
                    t.reasonCutting,
                  ])
                    ActionChip(
                      label: Text(reason),
                      onPressed: () => d.reason.text = reason,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
