import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/hours.dart';
import '../../core/money.dart';
import '../../data/helper.dart';
import '../../data/helper_repository.dart';
import '../../data/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../../state/helper_store.dart';
import '../khata/form_parts.dart';
import '../widgets/balance_chip.dart';
import 'helper_day_form_page.dart';
import 'helper_form_page.dart';
import 'helper_payment_form_page.dart';
import 'helper_slip_page.dart';

/// One helper: balance, buttons for hours / payment / slip, and the history.
class HelperDetailPage extends StatefulWidget {
  const HelperDetailPage({super.key, required this.helperId});

  final int helperId;

  @override
  State<HelperDetailPage> createState() => _HelperDetailPageState();
}

class _HelperDetailPageState extends State<HelperDetailPage> {
  List<HelperEntry> _entries = const [];
  bool _loaded = false;
  int _seen = -1;

  Future<void> _reload() async {
    final entries = await context.read<HelperStore>().ledger(widget.helperId);
    if (!mounted) return;
    setState(() {
      _entries = entries.reversed.toList(); // newest first
      _loaded = true;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.watch<HelperStore>().version;
    if (version != _seen) {
      _seen = version;
      _reload();
    }
  }

  Future<void> _pickSlipRange(Helper helper) async {
    final t = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final today = Dates.today();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
      helpText: t.slipPickRange,
    );
    if (range == null) return;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => HelperSlipPage(
          helperId: helper.id!,
          from: DateTime(range.start.year, range.start.month, range.start.day),
          to: DateTime(range.end.year, range.end.month, range.end.day),
        ),
      ),
    );
  }

  Future<void> _delete(Helper helper) async {
    final t = AppLocalizations.of(context);
    final store = context.read<HelperStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, title: t.deleteHelperTitle, body: t.deleteHelperBody)) return;
    try {
      await store.delete(helper.id!);
      navigator.pop();
    } on HelperHasRecordsException {
      messenger.showSnackBar(SnackBar(content: Text(t.cannotDeleteHelper)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  Future<void> _open(HelperEntry e, Helper helper) async {
    final store = context.read<HelperStore>();
    final navigator = Navigator.of(context);
    if (e.kind == HelperEntryKind.work) {
      final day = await store.dayOn(widget.helperId, e.date);
      if (day == null) return;
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => HelperDayFormPage(helper: helper, day: day)),
      );
    } else {
      final payment = await store.getPayment(e.sourceId);
      if (payment == null) return;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => HelperPaymentFormPage(helperId: widget.helperId, payment: payment),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final store = context.watch<HelperStore>();
    final summary = store.byId(widget.helperId);
    if (summary == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final helper = summary.helper;
    final store0 = context.read<HelperStore>();

    return Scaffold(
      appBar: AppBar(
        title: Text(helper.name),
        actions: [
          IconButton(
            tooltip: t.edit,
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => HelperFormPage(helper: helper)),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'toggle') {
                store0.setActive(helper.id!, !helper.isActive);
              } else if (value == 'delete') {
                _delete(helper);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'toggle',
                child: Text(helper.isActive ? t.markInactive : t.markActive),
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
                          t.helperPerHour(Money.format(helper.ratePerHourPaise)),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      BalanceChip(balancePaise: summary.balancePaise, large: true),
                    ],
                  ),
                  if (helper.phone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(helper.phone),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Stat(label: t.statEarned, value: Money.format(summary.earnedPaise)),
                      _Stat(label: t.statPaid, value: Money.format(summary.paidPaise)),
                      _Stat(label: t.slipColHours, value: Hours.format(summary.totalHours)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                        icon: const Icon(Icons.schedule),
                        label: Text(t.addHours),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => HelperDayFormPage(helper: helper)),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        icon: const Icon(Icons.payments_outlined),
                        label: Text(t.addPayment),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HelperPaymentFormPage(helperId: helper.id!),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(t.helperSlip),
                        onPressed: () => _pickSlipRange(helper),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (helper.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(helper.notes, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
          const SizedBox(height: 16),
          Text(t.helperHistory, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (!_loaded)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(t.helperHistoryEmpty, textAlign: TextAlign.center),
            )
          else
            for (final e in _entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EntryTile(entry: e, onTap: () => _open(e, helper)),
              ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.onTap});

  final HelperEntry entry;
  final VoidCallback onTap;

  static const Color _up = Color(0xFF2E7D32);
  static const Color _down = Color(0xFFB3261E);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final e = entry;
    final work = e.kind == HelperEntryKind.work;

    final title = work
        ? (e.overtimeHours > 0
              ? t.helperWorkedOvertime(Hours.format(e.hours), Hours.format(e.overtimeHours))
              : t.helperWorkedLine(Hours.format(e.hours)))
        : (e.mode == PaymentMode.upi
              ? '${t.ledgerPayment} • ${t.modeUpi}'
              : '${t.ledgerPayment} • ${t.modeCash}');
    final subtitle = [
      Dates.display(e.date),
      if (work) t.helperAtRate(Money.format(e.ratePaise)),
      if (e.text.isNotEmpty) e.text,
    ].join('  •  ');
    final color = work ? _up : _down;
    final amount = '${work ? '+' : '−'}${Money.format(e.signedPaise.abs())}';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(work ? Icons.schedule : Icons.payments_outlined, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amount,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    balanceLabel(t, e.balanceAfter),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
