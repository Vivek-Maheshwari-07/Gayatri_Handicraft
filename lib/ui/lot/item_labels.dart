import '../../data/lot.dart';
import '../../l10n/app_localizations.dart';

String categoryLabel(AppLocalizations t, ItemCategory category) {
  return switch (category) {
    ItemCategory.purse => t.categoryPurse,
    ItemCategory.kurti => t.categoryKurti,
    ItemCategory.coatSuit => t.categoryCoatSuit,
    ItemCategory.other => t.categoryOther,
  };
}

/// "Clutch • Red • Small", leaving out empty parts.
String itemTitle(LotItem item) {
  return [item.name, item.variety, item.size]
      .where((s) => s.trim().isNotEmpty)
      .join(' • ');
}
