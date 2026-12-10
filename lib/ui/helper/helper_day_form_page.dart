import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/hours.dart';
import '../../core/money.dart';
import '../../data/helper.dart';
import '../../l10n/app_localizations.dart';
import '../../state/helper_store.dart';
import '../common/unsaved_changes_guard.dart';
import '../khata/form_parts.dart';

/// Hours of one helper on one day. A helper has one entry per day, so choosing
/// a day that already has hours opens that entry for changing.
class HelperDayFormPage extends StatefulWidget {
  const HelperDayFormPage({super.key, required this.helper, this.day});

  final Helper helper;
  final HelperDay? day;

  @override
  State<HelperDayFormPage> createState() => _HelperDayFormPageState();
}

class _HelperDayFormPageState extends State<HelperDayFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _hours = TextEditingController();
  final _overtime = TextEditingController();
  final _rate = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _date;
  late DateTime _initDate;
  String _initHours = '';
  String _initOvertime = '';
  String _initRate = '';
  String _initNotes = '';
  int? _existingId;
  bool _saving = false;
  bool _saved = false;

  bool get _editing => _existingId != null;

  bool get _isDirty {
    if (_saved) return false;
    return _date != _initDate ||
        _hours.text != _initHours ||
        _overtime.text != _initOvertime ||
        _rate.text != _initRate ||
        _notes.text != _initNotes;
  }

  @override
  void initState() {
    super.initState();
    final d = widget.day;
    _date = d?.date ?? Dates.today();
    _initDate = _date;
    _rate.text = Money.toInput(d?.ratePaise ?? widget.helper.ratePerHourPaise);
    _initRate = _rate.text;
    if (d != null) _fill(d);
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      if (d == null) _checkExisting(updateInitial: true);
    });
  }

  void _fill(HelperDay d, {bool updateInitial = true}) {
    _existingId = d.id;
    _hours.text = d.hours == 0 ? '' : Hours.format(d.hours);
    _overtime.text = d.overtimeHours == 0 ? '' : Hours.format(d.overtimeHours);
    _rate.text = Money.toInput(d.ratePaise);
    _notes.text = d.notes;
    if (updateInitial) {
      _initHours = _hours.text;
      _initOvertime = _overtime.text;
      _initRate = _rate.text;
      _initNotes = _notes.text;
    }
  }

  /// If the chosen day already has hours, show them so she can change them.
  Future<void> _checkExisting({bool updateInitial = false}) async {
    final store = context.read<HelperStore>();
    final found = await store.dayOn(widget.helper.id!, _date);
    if (!mounted) return;
    setState(() {
      if (found != null) {
        _fill(found, updateInitial: updateInitial);
      } else {
        _existingId = null;
      }
    });
  }

  @override
  void dispose() {
    _hours.dispose();
    _overtime.dispose();
    _rate.dispose();
    _notes.dispose();
    super.dispose();
  }

  HelperDay? _draft() {
    final hours = Hours.parse(_hours.text);
    final overtime = Hours.parse(_overtime.text);
    final rate = Money.parse(_rate.text);
    if (hours == null || overtime == null || rate == null || rate < 0) return null;
    return HelperDay(
      id: _existingId,
      helperId: widget.helper.id!,
      date: _date,
      hours: hours,
      overtimeHours: overtime,
      ratePaise: rate,
      notes: _notes.text,
    );
  }

  String? _hoursError(String? v, AppLocalizations t) {
    final h = Hours.parse(v ?? '');
    if (h == null) return t.hoursInvalid;
    final d = _draft();
    if (d != null && d.minutes <= 0) return t.hoursNeeded;
    if (d != null && d.minutes > 24 * 60) return t.hoursTooMany;
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = _draft();
    if (draft == null) return;
    final t = AppLocalizations.of(context);
    final store = context.read<HelperStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      await store.saveDay(draft);
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.hoursSaved)));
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
    if (!await confirmDelete(context, title: t.deleteHoursTitle, body: t.deleteHoursBody)) return;
    try {
      await store.deleteDay(_existingId!);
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
      listenable: Listenable.merge([_hours, _overtime, _rate, _notes]),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? t.editHours : t.addHours),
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
              Text(widget.helper.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              DatePickerField(
                label: t.hoursDay,
                date: _date,
                onChanged: (d) {
                  setState(() => _date = d);
                  if (widget.day == null) _checkExisting();
                },
              ),
              if (_editing && widget.day == null) ...[
                const SizedBox(height: 8),
                Text(
                  t.hoursDayExists,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.primary),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _hours,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.hoursWorked, suffixText: 'h'),
                validator: (v) => _hoursError(v, t),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _overtime,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.hoursOvertime, suffixText: 'h'),
                validator: (v) => Hours.parse(v ?? '') == null ? t.hoursInvalid : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: t.hoursRate, prefixText: '₹ '),
                validator: (v) {
                  final paise = Money.parse(v ?? '');
                  return (paise == null || paise < 0) ? t.rateInvalid : null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t.paymentNotes),
              ),
              const SizedBox(height: 14),
              ListenableBuilder(
                listenable: Listenable.merge([_hours, _overtime, _rate]),
                builder: (context, _) {
                  final d = _draft();
                  final earns = d == null || d.minutes <= 0 || d.minutes > 24 * 60 ? 0 : d.earnedPaise;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      t.hoursEarns(Money.format(earns)),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  );
                },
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
