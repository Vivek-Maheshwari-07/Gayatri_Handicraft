import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/report.dart';
import '../../data/report_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../state/backup_store.dart';
import '../../state/helper_store.dart';
import '../../state/karigar_store.dart';
import '../../state/ledger_store.dart';
import '../../state/lot_store.dart';
import '../../state/online_backup_store.dart';
import '../backup/backup_page.dart';
import '../karigar/karigar_detail_page.dart';
import '../lot/lot_detail_page.dart';
import '../report/report_page.dart';

/// Home: what is owed, what is pending, what is late.
class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  /// A backup older than this many days gets a reminder.
  static const int backupReminderDays = 7;

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  DashboardData? _data;
  Object? _key;

  Future<void> _reload() async {
    final repo = context.read<ReportRepository>();
    try {
      final data = await repo.dashboard();
      if (!mounted) return;
      setState(() => _data = data);
    } catch (_) {
      // Keep what is on screen; the money cards above do not need this.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Anything that can change these numbers bumps one of these.
    final karigars = context.watch<KarigarStore>();
    final key = Object.hash(
      context.watch<LotStore>().version,
      context.watch<LedgerStore>().version,
      context.watch<HelperStore>().version,
      context.watch<BackupStore>().version,
      context.watch<OnlineBackupStore>().version,
      Object.hashAll(karigars.all.map((s) => s.karigar.name)),
    );
    if (key != _key) {
      _key = key;
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final karigars = context.watch<KarigarStore>();
    final helpers = context.watch<HelperStore>();
    final data = _data;

    final owed = karigars.all.where((s) => s.balancePaise > 0).toList()
      ..sort((a, b) => b.balancePaise.compareTo(a.balancePaise));

    return Scaffold(
      appBar: AppBar(
        title: Text(t.appTitle),
        actions: [
          IconButton(
            tooltip: t.reportsTitle,
            icon: const Icon(Icons.bar_chart),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReportPage()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (data != null) ..._backupReminder(context, data),
          Text(t.overviewTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          _StatCard(
            label: t.statActiveKarigars,
            value: '${karigars.activeCount}',
            icon: Icons.groups,
          ),
          const SizedBox(height: 10),
          _StatCard(
            label: t.statToPay,
            value: Money.format(karigars.totalToPayPaise),
            icon: Icons.account_balance_wallet_outlined,
          ),
          const SizedBox(height: 10),
          _StatCard(
            label: t.statAdvance,
            value: Money.format(karigars.totalAdvancePaise),
            icon: Icons.savings_outlined,
          ),
          const SizedBox(height: 10),
          _StatCard(
            label: t.statHelpersToPay,
            value: Money.format(helpers.totalToPayPaise),
            icon: Icons.engineering_outlined,
          ),
          if (data != null) ...[
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _MiniStat(label: t.statOpenLots, value: '${data.openLots}')),
                  const SizedBox(width: 10),
                  Expanded(child: _MiniStat(label: t.statPendingPieces, value: '${data.pendingPieces}')),
                  const SizedBox(width: 10),
                  Expanded(child: _MiniStat(label: t.statReceivedToday, value: '${data.receivedToday}')),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(t.overviewLate, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (data.lateLots.isEmpty)
              Card(
                child: ListTile(
                  leading: Icon(Icons.check_circle_outline, color: Colors.green.shade700),
                  title: Text(t.overviewNoLate),
                ),
              )
            else ...[
              for (final late in data.lateLots)
                Card(
                  child: ListTile(
                    leading: Icon(Icons.schedule, color: scheme.error),
                    title: Text(late.karigarName),
                    subtitle: Text(
                      t.overviewLateLine(late.billNo, Dates.display(late.dueDate), late.pending),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LotDetailPage(lotId: late.lotId, karigarId: late.karigarId),
                      ),
                    ),
                  ),
                ),
              if (data.lateCount > data.lateLots.length)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 2),
                  child: Text(
                    t.overviewLateMore(data.lateCount - data.lateLots.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.error),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 22),
          Text(t.overviewOwed, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (owed.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(t.overviewOwedNone),
            )
          else
            for (final s in owed.take(5))
              Card(
                child: ListTile(
                  title: Text(s.karigar.name),
                  trailing: Text(
                    Money.format(s.balancePaise),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFB3261E),
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => KarigarDetailPage(karigarId: s.karigar.id!),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  List<Widget> _backupReminder(BuildContext context, DashboardData data) {
    if (!data.hasData) return const [];
    final t = AppLocalizations.of(context);
    final last = data.lastBackup;
    final days = last == null ? null : Dates.today().difference(last).inDays;
    if (days != null && days < OverviewPage.backupReminderDays) return const [];
    final scheme = Theme.of(context).colorScheme;

    return [
      Card(
        color: scheme.secondaryContainer,
        child: ListTile(
          leading: Icon(Icons.cloud_upload_outlined, color: scheme.onSecondaryContainer),
          title: Text(
            t.backupReminderTitle,
            style: TextStyle(color: scheme.onSecondaryContainer, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            days == null ? t.backupReminderNever : t.backupReminderOld(days),
            style: TextStyle(color: scheme.onSecondaryContainer),
          ),
          trailing: Icon(Icons.chevron_right, color: scheme.onSecondaryContainer),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const BackupPage()),
          ),
        ),
      ),
      const SizedBox(height: 14),
    ];
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: scheme.primary, size: 30),
            const SizedBox(width: 14),
            Expanded(child: Text(label)),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
