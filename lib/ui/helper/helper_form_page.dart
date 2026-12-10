import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../core/phone.dart';
import '../../data/helper.dart';
import '../../l10n/app_localizations.dart';
import '../../state/helper_store.dart';
import '../common/unsaved_changes_guard.dart';

/// Add a helper, or edit one when [helper] is given. A new rate only counts
/// for hours entered afterwards.
class HelperFormPage extends StatefulWidget {
  const HelperFormPage({super.key, this.helper});

  final Helper? helper;

  @override
  State<HelperFormPage> createState() => _HelperFormPageState();
}

class _HelperFormPageState extends State<HelperFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _rate;
  late final TextEditingController _notes;
  bool _saving = false;
  bool _saved = false;
  late final String _initRate;

  bool get _isDirty {
    if (_saved) return false;
    final h = widget.helper;
    return _name.text != (h?.name ?? '') ||
        _phone.text != (h?.phone ?? '') ||
        _rate.text != _initRate ||
        _notes.text != (h?.notes ?? '');
  }

  @override
  void initState() {
    super.initState();
    final h = widget.helper;
    _name = TextEditingController(text: h?.name ?? '');
    _phone = TextEditingController(text: h?.phone ?? '');
    _initRate = h == null ? '' : Money.toInput(h.ratePerHourPaise);
    _rate = TextEditingController(text: _initRate);
    _notes = TextEditingController(text: h?.notes ?? '');
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _rate.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<HelperStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);

    setState(() => _saving = true);
    try {
      final base = widget.helper ?? const Helper(name: '');
      await store.save(
        base.copyWith(
          name: _name.text,
          phone: _phone.text,
          ratePerHourPaise: Money.parse(_rate.text)!,
          notes: _notes.text,
        ),
      );
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.helperSaved)));
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final editing = widget.helper != null;

    return UnsavedChangesGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge([_name, _phone, _rate, _notes]),
      child: Scaffold(
        appBar: AppBar(title: Text(editing ? t.editHelper : t.addHelper)),
        body: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                autofocus: !editing,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.fieldName),
                validator: (v) => (v == null || v.trim().isEmpty) ? t.nameRequired : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.fieldPhone),
                validator: (v) => Phone.isValid(v ?? '') ? null : t.phoneInvalid,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.helperRate, prefixText: '₹ '),
                validator: (v) {
                  final paise = Money.parse(v ?? '');
                  return (paise == null || paise <= 0) ? t.rateInvalid : null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t.fieldNotes),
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
