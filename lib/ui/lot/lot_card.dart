import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/lot.dart';
import '../../l10n/app_localizations.dart';
import 'lot_detail_page.dart';

/// One row in a karigar's lot list.
class LotCard extends StatelessWidget {
  const LotCard({super.key, required this.summary});

  final LotSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lot = summary.lot;
    final late = summary.isLate(Dates.today());

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LotDetailPage(lotId: lot.id!, karigarId: lot.karigarId),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.lotBillTitle(lot.billNo),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (late)
                    _Tag(label: t.lotLate, color: scheme.error)
                  else if (summary.isDone)
                    _Tag(label: t.lotDone, color: const Color(0xFF2E7D32)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  t.lotGivenOn(Dates.display(lot.issueDate)),
                  if (lot.dueDate != null) t.lotDueOn(Dates.display(lot.dueDate!)),
                ].join('  •  '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(t.lotPiecesGiven(summary.issued)),
                  const SizedBox(width: 14),
                  Text(
                    t.lotPiecesPending(summary.pending),
                    style: TextStyle(
                      color: summary.pending > 0 ? scheme.primary : scheme.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    Money.format(summary.orderValuePaise),
                    style: Theme.of(context).textTheme.titleSmall,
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

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}
