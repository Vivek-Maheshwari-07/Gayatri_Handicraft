import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/lot.dart';
import '../../l10n/app_localizations.dart';
import '../../state/lot_store.dart';

/// A read-only field that opens the date picker when tapped.
class DatePickerField extends StatelessWidget {
  const DatePickerField({
    super.key,
    required this.label,
    required this.date,
    required this.onChanged,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today, size: 20),
        ),
        child: Text(Dates.display(date)),
      ),
    );
  }
}

/// Optional link from a payment or penalty to one of the karigar's bills.
class BillPicker extends StatefulWidget {
  const BillPicker({
    super.key,
    required this.karigarId,
    required this.value,
    required this.onChanged,
  });

  final int karigarId;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  State<BillPicker> createState() => _BillPickerState();
}

class _BillPickerState extends State<BillPicker> {
  @override
  void initState() {
    super.initState();
    // Her lots may not have been loaded yet (for example when the khata page
    // is opened first).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = context.read<LotStore>();
      if (!store.hasLoaded(widget.karigarId)) store.load(widget.karigarId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lots = context.watch<LotStore>().lotsFor(widget.karigarId);
    final ids = lots.map((s) => s.lot.id).toSet();
    final selected = ids.contains(widget.value) ? widget.value : null;

    return DropdownButtonFormField<int?>(
      key: ValueKey('${lots.length}-$selected'),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(labelText: t.forBill),
      items: [
        DropdownMenuItem<int?>(value: null, child: Text(t.noBill)),
        for (final LotSummary s in lots)
          DropdownMenuItem<int?>(
            value: s.lot.id,
            child: Text('${t.lotBillTitle(s.lot.billNo)}  •  ${Dates.display(s.lot.issueDate)}'),
          ),
      ],
      onChanged: widget.onChanged,
    );
  }
}

/// Asks "are you sure?" with Cancel and Delete. Returns true on Delete.
Future<bool> confirmDelete(BuildContext context, {required String title, required String body}) async {
  final t = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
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
  return ok == true;
}
