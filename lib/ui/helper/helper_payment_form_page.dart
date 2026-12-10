import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/helper.dart';
import '../../data/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../../state/helper_store.dart';
import '../common/unsaved_changes_guard.dart';
import '../khata/form_parts.dart';

/// Money given to a helper (wages or an advance). Pass [payment] to change or
/// delete one.
class HelperPaymentFormPage extends StatefulWidget {
  const HelperPaymentFormPage({super.key, required this.helperId, this.payment});

  final int helperId;
  final HelperPayment? payment;

  @override
  State<HelperPaymentFormPage> createState() => _HelperPaymentFormPageState();
}

class _HelperPaymentFormPageState extends State<HelperPaymentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _date;
  late DateTime _initDate;
  late PaymentMode _mode;
  late PaymentMode _initMode;
  String _initAmount = '';
  String _initNotes = '';
  bool _saving = false;
  bool _saved = false;

  bool get _editing => widget.payment != null;

  bool get _isDirty {
    if (_saved) return false;
    return _date != _initDate ||
        _mode != _initMode ||
        _amount.text != _initAmount ||
        _notes.text != _initNotes;
  }

  @override
  void initState() {
    super.initState();
    final p = widget.payment;
    _date = p?.date ?? Dates.today();
    _initDate = _date;
    _mode = p?.mode ?? PaymentMode.cash;
    _initMode = _mode;
    if (p != null) {
      _amount.text = Money.toInput(p.amountPaise);
      _notes.text = p.notes;
      _initAmount = _amount.text;
      _initNotes = _notes.text;
    }
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    final store = context.read<HelperStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      await store.savePayment(
        HelperPayment(
          id: widget.payment?.id,
          helperId: widget.helperId,
          date: _date,
          amountPaise: Money.parse(_amount.text)!,
          mode: _mode,
          notes: _notes.text,
        ),
      );
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.helperPaymentSaved)));
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final store = context.read<HelperStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, title: t.deletePaymentTitle, body: t.deletePaymentBody)) return;
    try {
      await store.deletePayment(widget.payment!.id!);
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final current = context.watch<HelperStore>().byId(widget.helperId)?.balancePaise ?? 0;
    // Balance without this payment (when editing, take its old amount back).
    final baseBalance = current + (widget.payment?.amountPaise ?? 0);

    return UnsavedChangesGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge([_amount, _notes]),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? t.editPayment : t.addPayment),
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
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: _amount,
                builder: (context, _) {
                  final paise = Money.parse(_amount.text);
                  if (paise == null || paise <= 0) return const SizedBox.shrink();
                  final after = baseBalance - paise;
                  final text = after > 0
                      ? t.afterToPay(Money.format(after))
                      : after < 0
                      ? t.afterAdvance(Money.format(-after))
                      : t.afterSettled;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(text),
                  );
                },
              ),
              const SizedBox(height: 14),
              DatePickerField(
                label: t.paymentDate,
                date: _date,
                onChanged: (d) => setState(() => _date = d),
              ),
              const SizedBox(height: 14),
              Text(t.paymentMode, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<PaymentMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: PaymentMode.cash, label: Text(t.modeCash)),
                  ButtonSegment(value: PaymentMode.upi, label: Text(t.modeUpi)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t.paymentNotes),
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
