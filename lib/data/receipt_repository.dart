import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'receipt.dart';

enum ReceiptProblem {
  /// No line has any piece in it.
  noPieces,

  /// More good + waste pieces than were given in the lot.
  moreThanIssued,

  /// A line points to an item that is not part of this lot.
  wrongLot,
}

class ReceiptException implements Exception {
  const ReceiptException(this.problem);

  final ReceiptProblem problem;

  @override
  String toString() => 'ReceiptException($problem)';
}

class ReceiptRepository {
  ReceiptRepository(this._db);

  final Database _db;

  /// Saves a new receipt (no id) or changes an existing one. Lines without any
  /// piece are dropped. Returns the receipt id. Throws [ReceiptException].
  Future<int> save(Receipt receipt) async {
    final lines = receipt.lines.where((l) => !l.isEmpty).toList();
    if (lines.isEmpty) {
      throw const ReceiptException(ReceiptProblem.noPieces);
    }

    return _db.transaction((txn) async {
      var receiptId = receipt.id;
      final values = <String, Object?>{
        'lot_id': receipt.lotId,
        'receipt_date': Dates.toDb(receipt.date),
        'notes': receipt.notes.trim(),
      };
      if (receiptId == null) {
        values['created_at'] = DateTime.now().millisecondsSinceEpoch;
        receiptId = await txn.insert('receipts', values);
      } else {
        await txn.update('receipts', values, where: 'id = ?', whereArgs: [receiptId]);
        await txn.delete('receipt_lines', where: 'receipt_id = ?', whereArgs: [receiptId]);
      }

      for (final line in lines) {
        final item = await txn.query(
          'lot_items',
          columns: ['lot_id', 'qty_issued'],
          where: 'id = ?',
          whereArgs: [line.lotItemId],
        );
        if (item.isEmpty || item.first['lot_id'] != receipt.lotId) {
          throw const ReceiptException(ReceiptProblem.wrongLot);
        }

        // Good and waste pieces over all receipts can never be more than the
        // pieces that were given. (The old lines of this receipt are already
        // deleted above, so they are not counted twice.)
        final done = await txn.rawQuery(
          'SELECT COALESCE(SUM(good_qty + waste_qty), 0) AS done '
          'FROM receipt_lines WHERE lot_item_id = ?',
          [line.lotItemId],
        );
        final alreadyDone = done.first['done'] as int;
        final issued = item.first['qty_issued'] as int;
        if (alreadyDone + line.goodQty + line.wasteQty > issued) {
          throw const ReceiptException(ReceiptProblem.moreThanIssued);
        }

        await txn.insert('receipt_lines', {
          'receipt_id': receiptId,
          'lot_item_id': line.lotItemId,
          'good_qty': line.goodQty,
          'repair_qty': line.repairQty,
          'waste_qty': line.wasteQty,
          'defect_reason': line.defectReason.trim(),
        });
      }
      return receiptId;
    });
  }

  Future<void> delete(int receiptId) async {
    await _db.delete('receipts', where: 'id = ?', whereArgs: [receiptId]);
  }

  Future<Receipt?> get(int receiptId) async {
    final rows = await _db.query('receipts', where: 'id = ?', whereArgs: [receiptId]);
    if (rows.isEmpty) return null;
    return (await _withLines(rows)).single;
  }

  /// Receipts of a lot, newest first.
  Future<List<Receipt>> forLot(int lotId) async {
    final rows = await _db.query(
      'receipts',
      where: 'lot_id = ?',
      whereArgs: [lotId],
      orderBy: 'receipt_date DESC, id DESC',
    );
    return _withLines(rows);
  }

  Future<List<Receipt>> _withLines(List<Map<String, Object?>> receiptRows) async {
    final result = <Receipt>[];
    for (final row in receiptRows) {
      final lineRows = await _db.rawQuery(
        '''
        SELECT rl.*, li.name, li.variety, li.size, li.rate_paise
        FROM receipt_lines rl
        JOIN lot_items li ON li.id = rl.lot_item_id
        WHERE rl.receipt_id = ?
        ORDER BY rl.id
        ''',
        [row['id']],
      );
      result.add(
        Receipt(
          id: row['id'] as int,
          lotId: row['lot_id'] as int,
          date: Dates.fromDb(row['receipt_date'] as String),
          notes: row['notes'] as String,
          lines: lineRows.map(ReceiptLine.fromRow).toList(),
        ),
      );
    }
    return result;
  }
}
