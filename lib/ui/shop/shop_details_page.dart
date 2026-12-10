import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/phone.dart';
import '../../data/bill.dart';
import '../../data/bill_repository.dart';
import '../../l10n/app_localizations.dart';
import '../common/unsaved_changes_guard.dart';

/// The shop name, phone, tagline, e-mail and address printed on every bill.
class ShopDetailsPage extends StatefulWidget {
  const ShopDetailsPage({super.key});

  @override
  State<ShopDetailsPage> createState() => _ShopDetailsPageState();
}

class _ShopDetailsPageState extends State<ShopDetailsPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _gujaratiName = TextEditingController();
  final _tagline = TextEditingController();
  final _phone2 = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  ShopInfo? _shop;
  bool _saving = false;
  bool _saved = false;
  bool _started = false;

  bool get _isDirty {
    if (_saved || _shop == null) return false;
    final s = _shop!;
    return _name.text != s.name ||
        _phone.text != s.phone ||
        _gujaratiName.text != s.gujaratiName ||
        _tagline.text != s.tagline ||
        _phone2.text != s.phone2 ||
        _email.text != s.email ||
        _address.text != s.address;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.read<BillRepository>().shop().then((shop) {
      if (!mounted) return;
      setState(() {
        _shop = shop;
        _name.text = shop.name;
        _phone.text = shop.phone;
        _gujaratiName.text = shop.gujaratiName;
        _tagline.text = shop.tagline;
        _phone2.text = shop.phone2;
        _email.text = shop.email;
        _address.text = shop.address;
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _gujaratiName.dispose();
    _tagline.dispose();
    _phone2.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final t = AppLocalizations.of(context);
    final repo = context.read<BillRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await repo.saveDetails(
        name: _name.text,
        phone: _phone.text,
        gujaratiName: _gujaratiName.text,
        tagline: _tagline.text,
        phone2: _phone2.text,
        email: _email.text,
        address: _address.text,
      );
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.shopSaved)));
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  String? _validateEmail(String? v, AppLocalizations t) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return null;
    final at = text.indexOf('@');
    if (at <= 0 || !text.substring(at + 1).contains('.')) {
      return t.emailInvalid;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final shop = _shop;
    return UnsavedChangesGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge([
        _name,
        _phone,
        _gujaratiName,
        _tagline,
        _phone2,
        _email,
        _address,
      ]),
      child: Scaffold(
        appBar: AppBar(title: Text(t.shopDetails)),
      body: shop == null
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? t.shopNameRequired : null,
                    decoration: InputDecoration(labelText: t.shopNameLabel),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    validator: (v) => Phone.isValid(v ?? '') ? null : t.phoneInvalid,
                    decoration: InputDecoration(labelText: t.fieldPhone),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _gujaratiName,
                    decoration: InputDecoration(labelText: t.shopGujaratiName),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tagline,
                    decoration: InputDecoration(labelText: t.shopTagline),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone2,
                    keyboardType: TextInputType.phone,
                    validator: (v) => Phone.isValid(v ?? '') ? null : t.phoneInvalid,
                    decoration: InputDecoration(labelText: t.shopPhone2),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => _validateEmail(v, t),
                    decoration: InputDecoration(labelText: t.shopEmail),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: t.shopAddress,
                      hintText: t.shopAddressHint,
                    ),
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
    );
  }
}
