import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../data/backup_service.dart';
import '../../l10n/app_localizations.dart';

String backupProblemMessage(AppLocalizations t, BackupProblem reason) => switch (reason) {
  BackupProblem.unreadable => t.restoreBadFile,
  BackupProblem.notOurs => t.restoreNotOurs,
  BackupProblem.tooNew => t.restoreTooNew,
};

Future<bool> confirmRestoreDialog(BuildContext context, BackupSummary summary) async {
  final t = AppLocalizations.of(context);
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
  return ok == true;
}
