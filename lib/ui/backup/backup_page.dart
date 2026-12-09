import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/backup_service.dart';
import '../../l10n/app_localizations.dart';
import '../../state/backup_store.dart';

/// Make a backup file, share or save it, or put a backup file back.
class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  /// Buttons are off while something is going on (also while the owner picks
  /// a file or answers the question).
  bool _busy = false;

  /// The spinner is only for real work, never while waiting for the owner.
  bool _working = false;

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup({required bool share}) => _run(() async {
    final t = AppLocalizations.of(context);
    final store = context.read<BackupStore>();
    setState(() => _working = true);
    try {
      final done = share ? await store.backupAndShare() : await store.backupToPhone();
      if (done && mounted) _say(share ? t.backupShared : t.backupSaved);
    } catch (_) {
      if (mounted) _say(t.backupFailed);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  });

  Future<void> _restore() => _run(() async {
    final t = AppLocalizations.of(context);
    final store = context.read<BackupStore>();

    final String text;
    final BackupSummary summary;
    try {
      final picked = await store.pickBackup();
      if (picked == null) return;
      text = picked;
      summary = store.inspect(text);
    } on BackupException catch (e) {
      _say(switch (e.reason) {
        BackupProblem.unreadable => t.restoreBadFile,
        BackupProblem.notOurs => t.restoreNotOurs,
        BackupProblem.tooNew => t.restoreTooNew,
      });
      return;
    } catch (_) {
      _say(t.restoreBadFile);
      return;
    }
    if (!mounted) return;

    final created = summary.createdAt;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.restoreConfirmTitle),
        content: Text(
          t.restoreConfirmBody(
            created == null ? t.restoreUnknownDate : Dates.display(created),
            summary.karigars,
            summary.helpers,
            summary.lots,
            summary.payments,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.restoreAction),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _working = true);
    try {
      await store.restore(text);
      if (mounted) _say(t.restoreDone);
    } catch (_) {
      if (mounted) _say(t.restoreFailed);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final last = context.watch<BackupStore>().lastBackup;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(t.backupTitle)),
      body: SafeArea(
        child: ListView(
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
                        Icon(
                          last == null ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                          color: last == null ? scheme.error : Colors.green.shade700,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            last == null ? t.backupNever : t.backupLastOn(Dates.display(last)),
                            style: text.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(t.backupHelp),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _busy ? null : () => _backup(share: true),
              icon: const Icon(Icons.share),
              label: Text(t.backupShare),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
              child: Text(t.backupShareHint, style: text.bodySmall),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _backup(share: false),
              icon: const Icon(Icons.save_alt),
              label: Text(t.backupSave),
            ),
            const SizedBox(height: 28),
            Text(t.restoreTitle, style: text.titleMedium),
            const SizedBox(height: 6),
            Text(t.restoreHelp),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
              onPressed: _busy ? null : _restore,
              icon: const Icon(Icons.restore),
              label: Text(t.restorePick),
            ),
            if (_working)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
