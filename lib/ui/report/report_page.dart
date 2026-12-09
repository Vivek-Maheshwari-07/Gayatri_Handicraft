import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/hours.dart';
import '../../core/money.dart';
import '../../data/report.dart';
import '../../data/report_repository.dart';
import '../../l10n/app_localizations.dart';
import '../helper/helper_detail_page.dart';
import '../karigar/karigar_detail_page.dart';

enum _Range { today, last7, thisMonth, lastMonth, custom }

/// Pieces, work and payments between two dates.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  _Range _range = _Range.thisMonth;
  late DateTime _from;
  late DateTime _to;
  PeriodReport? _report;
  bool _failed = false;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    _applyRange(_Range.thisMonth);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  void _applyRange(_Range range) {
    final today = Dates.today();
    _range = range;
    switch (range) {
      case _Range.today:
        _from = _to = today;
      case _Range.last7:
        _from = today.subtract(const Duration(days: 6));
        _to = today;
      case _Range.thisMonth:
        _from = DateTime(today.year, today.month, 1);
        _to = today;
      case _Range.lastMonth:
        _from = DateTime(today.year, today.month - 1, 1);
        _to = DateTime(today.year, today.month, 0);
      case _Range.custom:
        break;
    }
  }

  Future<void> _load() async {
    final repo = context.read<ReportRepository>();
    final token = ++_token;
    try {
      final report = await repo.period(_from, _to);
      if (!mounted || token != _token) return;
      setState(() {
        _report = report;
        _failed = false;
      });
    } catch (_) {
      if (!mounted || token != _token) return;
      setState(() => _failed = true);
    }
  }

  Future<void> _choose(_Range range) async {
    if (range == _Range.custom) {
      final t = AppLocalizations.of(context);
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
        initialDateRange: DateTimeRange(start: _from, end: _to),
        helpText: t.reportPickRange,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _range = _Range.custom;
        _from = DateTime(picked.start.year, picked.start.month, picked.start.day);
        _to = DateTime(picked.end.year, picked.end.month, picked.end.day);
      });
    } else {
      setState(() => _applyRange(range));
    }
    _load();
  }

  String _label(_Range r, AppLocalizations t) => switch (r) {
    _Range.today => t.reportToday,
    _Range.last7 => t.reportLast7,
    _Range.thisMonth => t.reportThisMonth,
    _Range.lastMonth => t.reportLastMonth,
    _Range.custom => t.reportCustom,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final report = _report;

    return Scaffold(
      appBar: AppBar(title: Text(t.reportsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final r in _Range.values)
                ChoiceChip(
                  label: Text(_label(r, t)),
                  selected: _range == r,
                  onSelected: (_) => _choose(r),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _from == _to
                ? Dates.display(_from)
                : '${Dates.display(_from)} – ${Dates.display(_to)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          if (_failed)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(t.errorGeneric, textAlign: TextAlign.center),
            )
          else if (report == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (report.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(t.reportNothing, textAlign: TextAlign.center),
            )
          else
            ..._content(context, report, t),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, PeriodReport r, AppLocalizations t) {
    final text = Theme.of(context).textTheme;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.reportPieces, style: text.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Figure(label: t.reportGood, value: '${r.goodQty}'),
                  _Figure(label: t.reportRepair, value: '${r.repairQty}'),
                  _Figure(label: t.reportWaste, value: '${r.wasteQty}'),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _Line(
                label: t.reportKarigarWork,
                value: Money.format(r.karigarWorkPaise),
                help: t.reportKarigarWorkHelp,
              ),
              _Line(label: t.reportPaidKarigars, value: Money.format(r.karigarPaidPaise)),
              const Divider(height: 22),
              _Line(label: t.reportHelperHours, value: Hours.format(r.helperHours)),
              _Line(label: t.reportHelperEarned, value: Money.format(r.helperEarnedPaise)),
              _Line(label: t.reportHelperPaid, value: Money.format(r.helperPaidPaise)),
              const Divider(height: 22),
              _Line(label: t.reportWorkCost, value: Money.format(r.workCostPaise), strong: true),
              _Line(label: t.reportPaidOut, value: Money.format(r.paidPaise), strong: true),
            ],
          ),
        ),
      ),
      if (r.karigars.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text(t.reportKarigarsHeader, style: text.titleMedium),
        const SizedBox(height: 8),
        for (final k in r.karigars)
          Card(
            child: ListTile(
              title: Text(k.name),
              subtitle: Text(t.reportPieceLine(k.goodQty, k.repairQty, k.wasteQty)),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Money.format(k.workPaise),
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(t.reportPaidLine(Money.format(k.paidPaise)), style: text.labelSmall),
                ],
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KarigarDetailPage(karigarId: k.karigarId),
                ),
              ),
            ),
          ),
      ],
      if (r.helpers.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text(t.reportHelpersHeader, style: text.titleMedium),
        const SizedBox(height: 8),
        for (final h in r.helpers)
          Card(
            child: ListTile(
              title: Text(h.name),
              subtitle: Text(t.helperHours(Hours.format(h.hours))),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Money.format(h.earnedPaise),
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(t.reportPaidLine(Money.format(h.paidPaise)), style: text.labelSmall),
                ],
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HelperDetailPage(helperId: h.helperId),
                ),
              ),
            ),
          ),
      ],
    ];
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.help, this.strong = false});

  final String label;
  final String value;
  final String? help;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: strong ? text.titleSmall : text.bodyMedium),
                if (help != null) Text(help!, style: text.labelSmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: (strong ? text.titleMedium : text.bodyLarge)?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
