import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/lot.dart';
import '../../data/lot_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../state/lot_store.dart';
import '../common/unsaved_changes_guard.dart';
import 'item_labels.dart';

/// Give raw material to a karigar (new lot) or change an existing lot.
class LotFormPage extends StatefulWidget {
  const LotFormPage({super.key, required this.karigarId, this.lot});

  final int karigarId;
  final Lot? lot;

  @override
  State<LotFormPage> createState() => _LotFormPageState();
}

/// Text controllers for one item line while the form is open.
class _ItemDraft {
  _ItemDraft({
    this.id,
    this.category = ItemCategory.purse,
    String name = '',
    String variety = '',
    String size = '',
    String qty = '',
    String rate = '',
  }) : initCategory = category,
       initName = name,
       initVariety = variety,
       initSize = size,
       initQty = qty,
       initRate = rate,
       name = TextEditingController(text: name),
       variety = TextEditingController(text: variety),
       size = TextEditingController(text: size),
       qty = TextEditingController(text: qty),
       rate = TextEditingController(text: rate);

  factory _ItemDraft.from(LotItem item) => _ItemDraft(
    id: item.id,
    category: item.category,
    name: item.name,
    variety: item.variety,
    size: item.size,
    qty: '${item.qtyIssued}',
    rate: Money.toInput(item.ratePaise),
  );

  final int? id;
  final ItemCategory initCategory;
  final String initName;
  final String initVariety;
  final String initSize;
  final String initQty;
  final String initRate;
  ItemCategory category;
  final TextEditingController name;
  final TextEditingController variety;
  final TextEditingController size;
  final TextEditingController qty;
  final TextEditingController rate;
  final FocusNode nameFocus = FocusNode();

  bool get isDirty =>
      category != initCategory ||
      name.text != initName ||
      variety.text != initVariety ||
      size.text != initSize ||
      qty.text != initQty ||
      rate.text != initRate;

  void dispose() {
    name.dispose();
    variety.dispose();
    size.dispose();
    qty.dispose();
    rate.dispose();
    nameFocus.dispose();
  }
}

class _LotFormPageState extends State<LotFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _billNo = TextEditingController();
  final _raw = TextEditingController();
  final _notes = TextEditingController();
  final List<_ItemDraft> _items = [];

  late DateTime _issueDate;
  late DateTime _initIssueDate;
  DateTime? _dueDate;
  DateTime? _initDueDate;
  String _initBillNo = '';
  String _initRaw = '';
  String _initNotes = '';
  int _initItemCount = 0;
  List<String> _names = const [];
  bool _saving = false;
  bool _saved = false;

  bool get _editing => widget.lot != null;

  bool get _isDirty {
    if (_saved) return false;
    if (_billNo.text != _initBillNo ||
        _raw.text != _initRaw ||
        _notes.text != _initNotes ||
        _issueDate != _initIssueDate ||
        _dueDate != _initDueDate ||
        _items.length != _initItemCount) {
      return true;
    }
    return _items.any((d) => d.isDirty);
  }

  @override
  void initState() {
    super.initState();
    final lot = widget.lot;
    if (lot == null) {
      _issueDate = Dates.today();
      _initIssueDate = _issueDate;
      _addItem();
      _initItemCount = _items.length;
      _loadNextBillNo();
    } else {
      _billNo.text = lot.billNo;
      _initBillNo = _billNo.text;
      _issueDate = lot.issueDate;
      _initIssueDate = _issueDate;
      _dueDate = lot.dueDate;
      _initDueDate = _dueDate;
      if (lot.rawMaterialPaise > 0) {
        _raw.text = Money.toInput(lot.rawMaterialPaise);
        _initRaw = _raw.text;
      }
      _notes.text = lot.notes;
      _initNotes = _notes.text;
      for (final item in lot.items) {
        _attach(_ItemDraft.from(item));
      }
      _initItemCount = _items.length;
    }
    _loadNames();
    // An old "saved" message must not cover the Save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _billNo.dispose();
    _raw.dispose();
    _notes.dispose();
    for (final d in _items) {
      d.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNextBillNo() async {
    final next = await context.read<LotStore>().nextBillNo(widget.karigarId);
    if (mounted && _billNo.text.isEmpty) {
      _initBillNo = next;
      _billNo.text = next;
    }
  }

  Future<void> _loadNames() async {
    final names = await context.read<LotStore>().itemNames();
    if (mounted) setState(() => _names = names);
  }

  void _attach(_ItemDraft draft) {
    // When the owner leaves the name field, fill the rate used last time.
    draft.nameFocus.addListener(() {
      if (!draft.nameFocus.hasFocus) _suggestRate(draft, draft.name.text);
    });
    _items.add(draft);
  }

  void _addItem() => _attach(_ItemDraft());

  Future<void> _suggestRate(_ItemDraft draft, String name) async {
    if (name.trim().isEmpty || draft.rate.text.trim().isNotEmpty) return;
    final rate = await context.read<LotStore>().lastRatePaise(name);
    if (rate != null && mounted && draft.rate.text.trim().isEmpty) {
      draft.rate.text = Money.toInput(rate);
    }
  }

  Future<void> _pickDate({required bool due}) async {
    final initial = due ? (_dueDate ?? _issueDate) : _issueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (due) {
        _dueDate = picked;
      } else {
        _issueDate = picked;
      }
    });
  }

  Future<bool> _confirmDuplicateBillNo(String billNo) async {
    final t = AppLocalizations.of(context);
    final use = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.billNoUsedTitle),
        content: Text(t.billNoUsedBody(billNo)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.changeIt),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.useAnyway),
          ),
        ],
      ),
    );
    return use == true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<LotStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);

    final billNo = _billNo.text.trim();
    final duplicate = await store.billNoExists(
      widget.karigarId,
      billNo,
      excludeLotId: widget.lot?.id,
    );
    if (duplicate) {
      if (!mounted) return;
      if (!await _confirmDuplicateBillNo(billNo)) return;
    }

    final lot = Lot(
      id: widget.lot?.id,
      karigarId: widget.karigarId,
      billNo: billNo,
      issueDate: _issueDate,
      dueDate: _dueDate,
      rawMaterialPaise: Money.parse(_raw.text) ?? 0,
      notes: _notes.text,
      items: [
        for (final d in _items)
          LotItem(
            id: d.id,
            category: d.category,
            name: d.name.text,
            variety: d.variety.text,
            size: d.size.text,
            qtyIssued: int.parse(d.qty.text.trim()),
            ratePaise: Money.parse(d.rate.text)!,
          ),
      ],
    );

    setState(() => _saving = true);
    try {
      if (_editing) {
        await store.update(lot);
      } else {
        await store.create(lot);
      }
      _saved = true;
      messenger.showSnackBar(SnackBar(content: Text(t.lotSaved)));
      navigator.pop();
    } on LotEditException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (e.problem) {
            LotEditProblem.removedItemHasReceipts => t.lotErrRemovedItem,
            LotEditProblem.qtyBelowReceived => t.lotErrQty,
          }),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return UnsavedChangesGuard(
      isDirty: () => _isDirty,
      listenable: Listenable.merge([
        _billNo,
        _raw,
        _notes,
        for (final d in _items) ...[d.name, d.variety, d.size, d.qty, d.rate],
      ]),
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? t.editLot : t.newLot)),
        body: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _billNo,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.lotBillNo),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? t.billNoRequired : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _DateField(
                      label: t.lotIssueDate,
                      value: Dates.display(_issueDate),
                      onTap: () => _pickDate(due: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateField(
                      label: t.lotDueDate,
                      value: _dueDate == null
                          ? t.lotDueDateNone
                          : Dates.display(_dueDate!),
                      onTap: () => _pickDate(due: true),
                      onClear: _dueDate == null
                          ? null
                          : () => setState(() => _dueDate = null),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(t.itemsTitle, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (var i = 0; i < _items.length; i++)
                Padding(
                  key: ObjectKey(_items[i]),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ItemCard(
                    number: i + 1,
                    draft: _items[i],
                    names: _names,
                    canRemove: _items.length > 1,
                    onRemove: () => setState(() => _items.removeAt(i).dispose()),
                    onCategory: (c) => setState(() => _items[i].category = c),
                    onNameChosen: (name) => _suggestRate(_items[i], name),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => setState(_addItem),
                icon: const Icon(Icons.add),
                label: Text(t.addItem),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _raw,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: t.lotRawMaterial,
                  prefixText: '₹ ',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  return Money.parse(v) == null ? t.amountInvalid : null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t.lotNotes),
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

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: onClear == null
              ? const Icon(Icons.calendar_today, size: 20)
              : IconButton(
                  icon: const Icon(Icons.clear, size: 20),
                  onPressed: onClear,
                ),
        ),
        child: Text(value),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.number,
    required this.draft,
    required this.names,
    required this.canRemove,
    required this.onRemove,
    required this.onCategory,
    required this.onNameChosen,
  });

  final int number;
  final _ItemDraft draft;
  final List<String> names;
  final bool canRemove;
  final VoidCallback onRemove;
  final ValueChanged<ItemCategory> onCategory;
  final ValueChanged<String> onNameChosen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.itemNumber(number),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (canRemove)
                  IconButton(
                    tooltip: t.removeItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: onRemove,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<ItemCategory>(
              initialValue: draft.category,
              decoration: InputDecoration(labelText: t.itemCategory),
              items: [
                for (final c in ItemCategory.values)
                  DropdownMenuItem(value: c, child: Text(categoryLabel(t, c))),
              ],
              onChanged: (c) {
                if (c != null) onCategory(c);
              },
            ),
            const SizedBox(height: 12),
            RawAutocomplete<String>(
              textEditingController: draft.name,
              focusNode: draft.nameFocus,
              optionsBuilder: (value) {
                final q = value.text.trim().toLowerCase();
                if (q.isEmpty) return const Iterable<String>.empty();
                return names
                    .where((n) => n.toLowerCase().contains(q) && n.toLowerCase() != q)
                    .take(5);
              },
              onSelected: onNameChosen,
              fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                return TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: t.itemName),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? t.required : null,
                );
              },
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220, maxWidth: 320),
                      child: ListView(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        children: [
                          for (final option in options)
                            ListTile(
                              dense: true,
                              title: Text(option),
                              onTap: () => onSelected(option),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: draft.variety,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.itemVariety),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: draft.size,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.itemSize),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: draft.qty,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.itemQty),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      return (n == null || n <= 0) ? t.qtyInvalid : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: draft.rate,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: t.itemRate,
                      prefixText: '₹ ',
                    ),
                    validator: (v) {
                      final paise = Money.parse(v ?? '');
                      return (paise == null || paise <= 0) ? t.rateInvalid : null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
