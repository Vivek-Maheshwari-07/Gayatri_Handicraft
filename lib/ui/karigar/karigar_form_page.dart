import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/phone.dart';
import '../../data/karigar.dart';
import '../../l10n/app_localizations.dart';
import '../../state/karigar_store.dart';
import '../common/unsaved_changes_guard.dart';

/// Add a new karigar, or edit an existing one when [karigar] is given.
class KarigarFormPage extends StatefulWidget {
  const KarigarFormPage({super.key, this.karigar});

  final Karigar? karigar;

  @override
  State<KarigarFormPage> createState() => _KarigarFormPageState();
}

class _KarigarFormPageState extends State<KarigarFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _area;
  late final TextEditingController _notes;
  bool _saving = false;
  bool _saved = false;

  bool get _isDirty {
    if (_saved) return false;
    final k = widget.karigar;
    return _name.text != (k?.name ?? '') ||
        _phone.text != (k?.phone ?? '') ||
        _area.text != (k?.area ?? '') ||
        _notes.text != (k?.notes ?? '');
  }

  @override
  void initState() {
    super.initState();
    final k = widget.karigar;
    _name = TextEditingController(text: k?.name ?? '');
    _phone = TextEditingController(text: k?.phone ?? '');
    _area = TextEditingController(text: k?.area ?? '');
    _notes = TextEditingController(text: k?.notes ?? '');
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _area.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<KarigarStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);

    setState(() => _saving = true);
    try {
      final base = widget.karigar ?? const Karigar(name: '');
      await store.save(
        base.copyWith(
          name: _name.text,
          phone: _phone.text,
          area: _area.text,
          notes: _notes.text,
        ),
      );
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.karigarSaved)));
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
    final editing = widget.karigar != null;

    return UnsavedChangesGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge([_name, _phone, _area, _notes]),
      child: Scaffold(
        appBar: AppBar(title: Text(editing ? t.editKarigar : t.addKarigar)),
        body: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.fieldName),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? t.nameRequired : null,
                autofocus: !editing,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.fieldPhone),
                validator: (v) =>
                    Phone.isValid(v ?? '') ? null : t.phoneInvalid,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _area,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.fieldArea),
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
