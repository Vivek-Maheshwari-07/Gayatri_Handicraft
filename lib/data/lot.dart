enum ItemCategory {
  purse('purse'),
  kurti('kurti'),
  coatSuit('coat_suit'),
  other('other');

  const ItemCategory(this.dbValue);

  final String dbValue;

  static ItemCategory fromDb(String value) => ItemCategory.values.firstWhere(
    (c) => c.dbValue == value,
    orElse: () => ItemCategory.other,
  );
}

/// One line of a lot, for example "Clutch, red, small: 50 pieces at ₹100".
class LotItem {
  const LotItem({
    this.id,
    this.category = ItemCategory.purse,
    required this.name,
    this.variety = '',
    this.size = '',
    required this.qtyIssued,
    required this.ratePaise,
    this.goodQty = 0,
    this.repairQty = 0,
    this.wasteQty = 0,
  });

  final int? id;
  final ItemCategory category;
  final String name;
  final String variety;
  final String size;
  final int qtyIssued;
  final int ratePaise;

  /// Totals over all receipts (filled when a lot is read from the database).
  final int goodQty;
  final int repairQty;
  final int wasteQty;

  /// Pieces still to come. Repair pieces are still pending: they go back to
  /// the karigar and return later as good pieces.
  int get pendingQty => qtyIssued - goodQty - wasteQty;

  /// Only good pieces are paid.
  int get earnedPaise => goodQty * ratePaise;

  int get orderValuePaise => qtyIssued * ratePaise;

  factory LotItem.fromRow(Map<String, Object?> row) {
    return LotItem(
      id: row['id'] as int,
      category: ItemCategory.fromDb(row['category'] as String),
      name: row['name'] as String,
      variety: row['variety'] as String,
      size: row['size'] as String,
      qtyIssued: row['qty_issued'] as int,
      ratePaise: row['rate_paise'] as int,
      goodQty: (row['good'] as int?) ?? 0,
      repairQty: (row['repair'] as int?) ?? 0,
      wasteQty: (row['waste'] as int?) ?? 0,
    );
  }
}

/// A lot of raw material given to one karigar. It is also her bill.
class Lot {
  const Lot({
    this.id,
    required this.karigarId,
    required this.billNo,
    required this.issueDate,
    this.dueDate,
    this.rawMaterialPaise = 0,
    this.notes = '',
    this.items = const [],
  });

  final int? id;
  final int karigarId;
  final String billNo;
  final DateTime issueDate;
  final DateTime? dueDate;

  /// Shown on the bill, never deducted from earnings.
  final int rawMaterialPaise;
  final String notes;
  final List<LotItem> items;

  int get issued => items.fold(0, (s, i) => s + i.qtyIssued);
  int get good => items.fold(0, (s, i) => s + i.goodQty);
  int get repair => items.fold(0, (s, i) => s + i.repairQty);
  int get waste => items.fold(0, (s, i) => s + i.wasteQty);
  int get pending => items.fold(0, (s, i) => s + i.pendingQty);
  int get earnedPaise => items.fold(0, (s, i) => s + i.earnedPaise);
  int get orderValuePaise => items.fold(0, (s, i) => s + i.orderValuePaise);

  bool get isDone => items.isNotEmpty && pending == 0;

  /// Late means: due date has passed and pieces are still pending.
  bool isLate(DateTime today) =>
      dueDate != null && dueDate!.isBefore(today) && pending > 0;
}

/// Totals for the lot list (the items themselves are not loaded).
class LotSummary {
  const LotSummary({
    required this.lot,
    required this.issued,
    required this.good,
    required this.repair,
    required this.waste,
    required this.orderValuePaise,
    required this.earnedPaise,
  });

  final Lot lot;
  final int issued;
  final int good;
  final int repair;
  final int waste;
  final int orderValuePaise;
  final int earnedPaise;

  int get pending => issued - good - waste;
  bool get isDone => issued > 0 && pending == 0;

  bool isLate(DateTime today) =>
      lot.dueDate != null && lot.dueDate!.isBefore(today) && pending > 0;
}
