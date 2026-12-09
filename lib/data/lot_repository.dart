import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'lot.dart';

enum LotEditProblem {
  /// An item that already has received pieces was removed.
  removedItemHasReceipts,

  /// Quantity was set lower than pieces already received.
  qtyBelowReceived,
}

class LotEditException implements Exception {
  const LotEditException(this.problem);

  final LotEditProblem problem;

  @override
  String toString() => 'LotEditException($problem)';
}

class LotRepository {
  LotRepository(this._db);

  final Database _db;

  /// Received totals of an item, as sub-selects (keeps queries readable).
  static const String _itemTotals = '''
    COALESCE((SELECT SUM(good_qty) FROM receipt_lines WHERE lot_item_id = li.id), 0) AS good,
    COALESCE((SELECT SUM(repair_qty) FROM receipt_lines WHERE lot_item_id = li.id), 0) AS repair,
    COALESCE((SELECT SUM(waste_qty) FROM receipt_lines WHERE lot_item_id = li.id), 0) AS waste
  ''';

  static Lot _lotFromRow(Map<String, Object?> row, [List<LotItem> items = const []]) {
    final due = row['due_date'] as String?;
    return Lot(
      id: row['id'] as int,
      karigarId: row['karigar_id'] as int,
      billNo: row['bill_no'] as String,
      issueDate: Dates.fromDb(row['issue_date'] as String),
      dueDate: due == null ? null : Dates.fromDb(due),
      rawMaterialPaise: row['raw_material_paise'] as int,
      notes: row['notes'] as String,
      items: items,
    );
  }

  /// Suggests the next bill number for a karigar: highest numeric bill number
  /// she has so far + 1 ("1" for her first lot). The owner can change it.
  Future<String> nextBillNo(int karigarId) async {
    final rows = await _db.query(
      'lots',
      columns: ['bill_no'],
      where: 'karigar_id = ?',
      whereArgs: [karigarId],
    );
    var highest = 0;
    for (final row in rows) {
      final n = int.tryParse((row['bill_no'] as String).trim());
      if (n != null && n > highest) highest = n;
    }
    return '${highest + 1}';
  }

  Future<bool> billNoExists(
    int karigarId,
    String billNo, {
    int? excludeLotId,
  }) async {
    final rows = await _db.query(
      'lots',
      columns: ['id'],
      where: 'karigar_id = ? AND bill_no = ?${excludeLotId == null ? '' : ' AND id <> ?'}',
      whereArgs: [karigarId, billNo.trim(), ?excludeLotId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> create(Lot lot) {
    return _db.transaction((txn) async {
      final lotId = await txn.insert('lots', _lotValues(lot)
        ..['created_at'] = DateTime.now().millisecondsSinceEpoch);
      for (final item in lot.items) {
        await txn.insert('lot_items', _itemValues(item, lotId));
      }
      return lotId;
    });
  }

  /// Saves changes to a lot and its items. Items with an id are updated, items
  /// without an id are added, items missing from [lot] are removed.
  /// Throws [LotEditException] when that would lose received pieces.
  Future<void> update(Lot lot) {
    final lotId = lot.id!;
    return _db.transaction((txn) async {
      await txn.update('lots', _lotValues(lot), where: 'id = ?', whereArgs: [lotId]);

      final existing = await txn.rawQuery(
        'SELECT li.id, $_itemTotals FROM lot_items li WHERE li.lot_id = ?',
        [lotId],
      );
      final kept = lot.items.where((i) => i.id != null).map((i) => i.id!).toSet();

      for (final row in existing) {
        final id = row['id'] as int;
        final received = (row['good'] as int) + (row['repair'] as int) + (row['waste'] as int);
        if (!kept.contains(id)) {
          if (received > 0) {
            throw const LotEditException(LotEditProblem.removedItemHasReceipts);
          }
          await txn.delete('lot_items', where: 'id = ?', whereArgs: [id]);
        }
      }

      for (final item in lot.items) {
        if (item.id == null) {
          await txn.insert('lot_items', _itemValues(item, lotId));
          continue;
        }
        final row = existing.firstWhere((r) => r['id'] == item.id);
        final good = row['good'] as int;
        final waste = row['waste'] as int;
        if (item.qtyIssued < good + waste) {
          throw const LotEditException(LotEditProblem.qtyBelowReceived);
        }
        await txn.update(
          'lot_items',
          _itemValues(item, lotId),
          where: 'id = ?',
          whereArgs: [item.id],
        );
      }
    });
  }

  /// Deletes the lot with its items and receipts. Payments that pointed at the
  /// lot stay, they just lose the link.
  Future<void> delete(int lotId) async {
    await _db.delete('lots', where: 'id = ?', whereArgs: [lotId]);
  }

  Future<Lot?> get(int lotId) async {
    final lotRows = await _db.query('lots', where: 'id = ?', whereArgs: [lotId]);
    if (lotRows.isEmpty) return null;
    final itemRows = await _db.rawQuery(
      'SELECT li.*, $_itemTotals FROM lot_items li WHERE li.lot_id = ? ORDER BY li.id',
      [lotId],
    );
    return _lotFromRow(lotRows.first, itemRows.map(LotItem.fromRow).toList());
  }

  /// Lots of one karigar, newest first, with piece and money totals.
  Future<List<LotSummary>> forKarigar(int karigarId) async {
    final rows = await _db.rawQuery('''
      SELECT l.*,
        COALESCE((SELECT SUM(qty_issued) FROM lot_items WHERE lot_id = l.id), 0) AS issued,
        COALESCE((SELECT SUM(qty_issued * rate_paise) FROM lot_items WHERE lot_id = l.id), 0) AS order_value,
        COALESCE((SELECT SUM(rl.good_qty) FROM receipt_lines rl
                  JOIN lot_items li ON li.id = rl.lot_item_id WHERE li.lot_id = l.id), 0) AS good,
        COALESCE((SELECT SUM(rl.repair_qty) FROM receipt_lines rl
                  JOIN lot_items li ON li.id = rl.lot_item_id WHERE li.lot_id = l.id), 0) AS repair,
        COALESCE((SELECT SUM(rl.waste_qty) FROM receipt_lines rl
                  JOIN lot_items li ON li.id = rl.lot_item_id WHERE li.lot_id = l.id), 0) AS waste,
        COALESCE((SELECT SUM(rl.good_qty * li.rate_paise) FROM receipt_lines rl
                  JOIN lot_items li ON li.id = rl.lot_item_id WHERE li.lot_id = l.id), 0) AS earned
      FROM lots l
      WHERE l.karigar_id = ?
      ORDER BY l.issue_date DESC, l.id DESC
    ''', [karigarId]);
    return rows
        .map(
          (r) => LotSummary(
            lot: _lotFromRow(r),
            issued: r['issued'] as int,
            good: r['good'] as int,
            repair: r['repair'] as int,
            waste: r['waste'] as int,
            orderValuePaise: r['order_value'] as int,
            earnedPaise: r['earned'] as int,
          ),
        )
        .toList();
  }

  /// Item names typed before, most recently used first. Used for suggestions.
  Future<List<String>> itemNames() async {
    final rows = await _db.rawQuery('''
      SELECT name FROM lot_items GROUP BY name COLLATE NOCASE
      ORDER BY MAX(id) DESC
    ''');
    return rows.map((r) => r['name'] as String).toList();
  }

  /// The rate used the last time an item with this name was given.
  Future<int?> lastRatePaise(String name) async {
    final rows = await _db.query(
      'lot_items',
      columns: ['rate_paise'],
      where: 'name = ? COLLATE NOCASE',
      whereArgs: [name.trim()],
      orderBy: 'id DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['rate_paise'] as int;
  }

  Map<String, Object?> _lotValues(Lot lot) => {
    'karigar_id': lot.karigarId,
    'bill_no': lot.billNo.trim(),
    'issue_date': Dates.toDb(lot.issueDate),
    'due_date': lot.dueDate == null ? null : Dates.toDb(lot.dueDate!),
    'raw_material_paise': lot.rawMaterialPaise,
    'notes': lot.notes.trim(),
  };

  Map<String, Object?> _itemValues(LotItem item, int lotId) => {
    'lot_id': lotId,
    'category': item.category.dbValue,
    'name': item.name.trim(),
    'variety': item.variety.trim(),
    'size': item.size.trim(),
    'qty_issued': item.qtyIssued,
    'rate_paise': item.ratePaise,
  };
}
