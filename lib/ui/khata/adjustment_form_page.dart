import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../../state/ledger_store.dart';
import '../common/unsaved_changes_guard.dart';
import 'form_parts.dart';

/// A penalty (deducted) or a bonus (added) for a karigar. Pass [adjustment]
/// to change or delete one.
class AdjustmentFormPage extends StatefulWidget {
  const AdjustmentFormPage({super.key, required this.karigarId, this.adjustment});

  final int karigarId;
  final Adjustment? adjustment;

  @override
  State<AdjustmentFormPage> createState() => _AdjustmentFormPageState();
}

class _AdjustmentFormPageState extends State<AdjustmentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  late DateTime _date;
  late DateTime _initDate;
  late AdjustmentKind _kind;
  late AdjustmentKind _initKind;
  int? _lotId;
  int? _initLotId;
  String _initAmount = '';
  String _initReason = '';
  bool _saving = false;
  bool _saved = false;

  bool get _editing => widget.adjustment != null;

  bool get _isDirty {
    if (_saved) return false;
    return _date != _initDate ||
        _kind != _initKind ||
        _lotId != _initLotId ||
        _amount.text != _initAmount ||
        _reason.text != _initReason;
  }

  @override
  void initState() {
    super.initState();
    final a = widget.adjustment;
    _date = a?.date ?? Dates.today();
    _initDate = _date;
    _kind = a?.kind ?? AdjustmentKind.penalty;
    _initKind = _kind;
    _lotId = a?.lotId;
    _initLotId = _lotId;
    if (a != null) {
      _amount.text = Money.toInput(a.amountPaise);
      _reason.text = a.reason;
      _initAmount = _amount.text;
      _initReason = _reason.text;
    }
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    final store = context.read<LedgerStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      await store.saveAdjustment(
        Adjustment(
          id: widget.adjustment?.id,
          karigarId: widget.karigarId,
          lotId: _lotId,
          date: _date,
          kind: _kind,
          amountPaise: Money.parse(_amount.text)!,
          reason: _reason.text,
        ),
      );
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.adjustmentSaved)));
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final store = context.read<LedgerStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, title: t.deleteAdjustmentTitle, body: t.deleteAdjustmentBody)) {
      return;
    }
    try {
      await store.deleteAdjustment(widget.adjustment!.id!);
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return UnsavedChangesGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge([_amount, _reason]),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? t.editAdjustment : t.adjustmentTitle),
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
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<AdjustmentKind>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: AdjustmentKind.penalty, label: Text(t.kindPenalty)),
                  ButtonSegment(value: AdjustmentKind.bonus, label: Text(t.kindBonus)),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              ),
              const SizedBox(height: 8),
              Text(
                _kind == AdjustmentKind.penalty ? t.adjustmentHelpPenalty : t.adjustmentHelpBonus,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.outline),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                autofocus: !_editing,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: t.paymentAmount, prefixText: '₹ '),
                validator: (v) {
                  final paise = Money.parse(v ?? '');
                  return (paise == null || paise <= 0) ? t.amountInvalid : null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _reason,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(labelText: t.adjustmentReason),
                validator: (v) => (v == null || v.trim().isEmpty) ? t.adjustmentReasonRequired : null,
              ),
              const SizedBox(height: 14),
              DatePickerField(
                label: t.adjustmentDate,
                date: _date,
                onChanged: (d) => setState(() => _date = d),
              ),
              const SizedBox(height: 14),
              BillPicker(
                karigarId: widget.karigarId,
                value: _lotId,
                onChanged: (id) => setState(() => _lotId = id),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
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
      ),
    );
  }
}
