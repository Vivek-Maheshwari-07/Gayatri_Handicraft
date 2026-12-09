import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/karigar.dart';
import '../../data/karigar_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../state/karigar_store.dart';
import '../../state/lot_store.dart';
import '../khata/adjustment_form_page.dart';
import '../khata/khata_page.dart';
import '../khata/payment_form_page.dart';
import '../lot/lot_card.dart';
import '../lot/lot_form_page.dart';
import '../widgets/balance_chip.dart';
import 'karigar_form_page.dart';

/// One karigar: contact details, balance and her lots.
class KarigarDetailPage extends StatefulWidget {
  const KarigarDetailPage({super.key, required this.karigarId});

  final int karigarId;

  @override
  State<KarigarDetailPage> createState() => _KarigarDetailPageState();
}

class _KarigarDetailPageState extends State<KarigarDetailPage> {
  @override
  void initState() {
    super.initState();
    // Load her lots when the page opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LotStore>().load(widget.karigarId);
    });
  }

  @override
  Widget build(BuildContext context) => _KarigarDetailView(karigarId: widget.karigarId);
}

class _KarigarDetailView extends StatelessWidget {
  const _KarigarDetailView({required this.karigarId});

  final int karigarId;

  Future<void> _confirmDelete(BuildContext context, Karigar karigar) async {
    final t = AppLocalizations.of(context);
    final store = context.read<KarigarStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.deleteKarigarTitle),
        content: Text(t.deleteKarigarBody(karigar.name)),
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
      await store.delete(karigarId);
      navigator.pop();
    } on KarigarHasRecordsException {
      messenger.showSnackBar(SnackBar(content: Text(t.cannotDeleteHasRecords)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final store = context.watch<KarigarStore>();
    final summary = store.byId(karigarId);

    // Deleted (or not loaded yet): show an empty page until we pop.
    if (summary == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final k = summary.karigar;
    final scheme = Theme.of(context).colorScheme;
    final lotStore = context.watch<LotStore>();
    final lots = lotStore.lotsFor(karigarId);

    return Scaffold(
      appBar: AppBar(
        title: Text(k.name),
        actions: [
          IconButton(
            tooltip: t.edit,
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => KarigarFormPage(karigar: k),
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'toggle') {
                store.setActive(karigarId, !k.isActive);
              } else if (value == 'delete') {
                _confirmDelete(context, k);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'toggle',
                child: Text(k.isActive ? t.markInactive : t.markActive),
              ),
              PopupMenuItem(value: 'delete', child: Text(t.delete)),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.khataTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      BalanceChip(balancePaise: summary.balancePaise, large: true),
                    ],
                  ),
                  if (summary.lotCount > 0) ...[
                    const SizedBox(height: 12),
                    Text(t.lotsCount(summary.lotCount)),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                        icon: const Icon(Icons.payments_outlined),
                        label: Text(t.addPayment),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PaymentFormPage(karigarId: karigarId),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: Text(t.viewKhata),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => KhataPage(karigarId: karigarId),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        icon: const Icon(Icons.tune),
                        label: Text(t.adjustmentTitle),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdjustmentFormPage(karigarId: karigarId),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.lotsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              FilledButton.tonalIcon(
                // The theme makes buttons full width; this one sits in a Row.
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LotFormPage(karigarId: karigarId),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: Text(t.newLot),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (lots.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                t.noLotsYet,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.outline,
                ),
              ),
            )
          else
            for (final lotSummary in lots)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LotCard(summary: lotSummary),
              ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.phone,
                  label: t.fieldPhone,
                  value: k.phone,
                ),
                _InfoRow(
                  icon: Icons.location_on_outlined,
                  label: t.fieldArea,
                  value: k.area,
                ),
                _InfoRow(
                  icon: Icons.notes,
                  label: t.fieldNotes,
                  value: k.notes,
                ),
                _InfoRow(
                  icon: k.isActive ? Icons.check_circle : Icons.pause_circle,
                  label: '',
                  value: k.isActive ? t.statusActive : t.statusInactive,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return ListTile(
      leading: Icon(icon),
      title: Text(value),
      subtitle: label.isEmpty ? null : Text(label),
    );
  }
}
