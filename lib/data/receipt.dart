/// One line of a receipt: what came back of one item of the lot.
///
/// * good   – finished pieces, these are paid,
/// * repair – defective pieces sent back to the karigar to be fixed
///            (still pending, they return later as good pieces),
/// * waste  – defective pieces that cannot be fixed, these are not paid.
class ReceiptLine {
  const ReceiptLine({
    this.id,
    required this.lotItemId,
    this.itemTitle = '',
    this.ratePaise = 0,
    this.goodQty = 0,
    this.repairQty = 0,
    this.wasteQty = 0,
    this.defectReason = '',
  });

  final int? id;
  final int lotItemId;

  /// Name, variety and size of the item (filled when read from the database).
  final String itemTitle;

  /// Rate of the item (filled when read from the database).
  final int ratePaise;

  final int goodQty;
  final int repairQty;
  final int wasteQty;
  final String defectReason;

  bool get isEmpty => goodQty == 0 && repairQty == 0 && wasteQty == 0;

  /// All pieces that physically came back on this line.
  int get arrivedQty => goodQty + repairQty + wasteQty;

  int get earnedPaise => goodQty * ratePaise;

  factory ReceiptLine.fromRow(Map<String, Object?> row) {
    return ReceiptLine(
      id: row['id'] as int,
      lotItemId: row['lot_item_id'] as int,
      itemTitle: [row['name'], row['variety'], row['size']]
          .map((v) => (v as String).trim())
          .where((s) => s.isNotEmpty)
          .join(' • '),
      ratePaise: row['rate_paise'] as int,
      goodQty: row['good_qty'] as int,
      repairQty: row['repair_qty'] as int,
      wasteQty: row['waste_qty'] as int,
      defectReason: row['defect_reason'] as String,
    );
  }
}

/// Pieces coming back from a karigar on one day, for one lot.
class Receipt {
  const Receipt({
    this.id,
    required this.lotId,
    required this.date,
    this.notes = '',
    this.lines = const [],
  });

  final int? id;
  final int lotId;
  final DateTime date;
  final String notes;
  final List<ReceiptLine> lines;

  int get goodQty => lines.fold(0, (s, l) => s + l.goodQty);
  int get repairQty => lines.fold(0, (s, l) => s + l.repairQty);
  int get wasteQty => lines.fold(0, (s, l) => s + l.wasteQty);
  int get earnedPaise => lines.fold(0, (s, l) => s + l.earnedPaise);
}
