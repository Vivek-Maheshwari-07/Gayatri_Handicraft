import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/karigar.dart';
import '../../l10n/app_localizations.dart';
import '../../state/karigar_store.dart';
import '../widgets/balance_chip.dart';
import 'karigar_detail_page.dart';
import 'karigar_form_page.dart';

class KarigarListPage extends StatelessWidget {
  const KarigarListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final store = context.watch<KarigarStore>();

    return Scaffold(
      appBar: AppBar(title: Text(t.karigarTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'karigar-list-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const KarigarFormPage()),
        ),
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(t.addKarigar),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: store.setQuery,
              decoration: InputDecoration(
                hintText: t.searchHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<KarigarFilter>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: KarigarFilter.active,
                  label: Text(t.filterActive),
                ),
                ButtonSegment(
                  value: KarigarFilter.inactive,
                  label: Text(t.filterInactive),
                ),
                ButtonSegment(value: KarigarFilter.all, label: Text(t.filterAll)),
              ],
              selected: {store.filter},
              onSelectionChanged: (s) => store.setFilter(s.first),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _Body(store: store)),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.store});

  final KarigarStore store;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    if (store.loading) {
      return const Center(child: CircularProgressIndicator());
    }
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
            store.isEmpty ? t.emptyKarigar : t.noMatches,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _KarigarTile(summary: items[index]),
    );
  }
}

class _KarigarTile extends StatelessWidget {
  const _KarigarTile({required this.summary});

  final KarigarSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final k = summary.karigar;
    final scheme = Theme.of(context).colorScheme;
    final details = [k.area, k.phone].where((s) => s.isNotEmpty).join('  •  ');

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => KarigarDetailPage(karigarId: k.id!),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: k.isActive
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                child: Text(
                  k.name.isEmpty ? '?' : k.name.characters.first.toUpperCase(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      k.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: k.isActive ? null : scheme.outline,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      t.lotsCount(summary.lotCount),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  BalanceChip(balancePaise: summary.balancePaise),
                  if (!k.isActive) ...[
                    const SizedBox(height: 6),
                    Text(
                      t.statusInactive,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.outline,
                      ),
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
