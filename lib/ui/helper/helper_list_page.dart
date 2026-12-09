import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/hours.dart';
import '../../core/money.dart';
import '../../data/helper.dart';
import '../../l10n/app_localizations.dart';
import '../../state/helper_store.dart';
import '../widgets/balance_chip.dart';
import 'helper_detail_page.dart';
import 'helper_form_page.dart';

/// The Helpers tab: shop and godown workers paid per hour.
class HelperListPage extends StatelessWidget {
  const HelperListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final store = context.watch<HelperStore>();

    return Scaffold(
      appBar: AppBar(title: Text(t.helpersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'helper-list-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HelperFormPage()),
        ),
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(t.addHelper),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: Text(t.filterInactive),
                selected: store.showInactive,
                onSelected: store.setShowInactive,
              ),
            ),
          ),
          Expanded(child: _Body(store: store)),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.store});

  final HelperStore store;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    if (store.loading) return const Center(child: CircularProgressIndicator());
    if (store.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.errorGeneric),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: store.load, child: Text(t.retry)),
          ],
        ),
      );
    }
    final items = store.visible;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            store.isEmpty ? t.emptyHelpers : t.noMatches,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _HelperTile(summary: items[index]),
    );
  }
}

class _HelperTile extends StatelessWidget {
  const _HelperTile({required this.summary});

  final HelperSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final h = summary.helper;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => HelperDetailPage(helperId: h.id!)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: h.isActive ? scheme.secondaryContainer : scheme.surfaceContainerHighest,
                child: Text(h.name.isEmpty ? '?' : h.name.characters.first.toUpperCase()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      h.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: h.isActive ? null : scheme.outline,
                      ),
                    ),
                    Text(
                      t.helperPerHour(Money.format(h.ratePerHourPaise)),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t.helperHours(Hours.format(summary.totalHours)),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.outline),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  BalanceChip(balancePaise: summary.balancePaise),
                  if (!h.isActive) ...[
                    const SizedBox(height: 6),
                    Text(
                      t.statusInactive,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.outline),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
