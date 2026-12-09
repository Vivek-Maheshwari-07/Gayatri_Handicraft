import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/bill.dart';
import '../../data/bill_repository.dart';
import '../../l10n/app_localizations.dart';

/// The shop name, phone and address printed on every bill. The address can be
/// changed here.
class ShopDetailsPage extends StatefulWidget {
  const ShopDetailsPage({super.key});

  @override
  State<ShopDetailsPage> createState() => _ShopDetailsPageState();
}

class _ShopDetailsPageState extends State<ShopDetailsPage> {
  final _address = TextEditingController();
  ShopInfo? _shop;
  bool _saving = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.read<BillRepository>().shop().then((shop) {
      if (!mounted) return;
      setState(() {
        _shop = shop;
        _address.text = shop.address;
      });
    });
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final repo = context.read<BillRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await repo.saveAddress(_address.text);
      messenger.showSnackBar(SnackBar(content: Text(t.shopSaved)));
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
    final shop = _shop;
    return Scaffold(
      appBar: AppBar(title: Text(t.shopDetails)),
      body: shop == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(shop.name, style: Theme.of(context).textTheme.headlineSmall),
                if (shop.phone.isNotEmpty) Text(shop.phone),
                const SizedBox(height: 20),
                TextField(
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
    );
  }
}
