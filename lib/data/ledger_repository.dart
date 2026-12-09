import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'ledger.dart';

class LedgerRepository {
  LedgerRepository(this._db);

  final Database _db;

  // ---- Payments ---------------------------------------------------------

  /// Adds a payment, or changes it when it has an id. Returns the id.
  Future<int> savePayment(Payment payment) async {
    if (payment.amountPaise <= 0) {
      throw ArgumentError.value(payment.amountPaise, 'amountPaise', 'must be above 0');
    }
    final values = <String, Object?>{
      'karigar_id': payment.karigarId,
      'lot_id': payment.lotId,
      'pay_date': Dates.toDb(payment.date),
      'amount_paise': payment.amountPaise,
      'mode': payment.mode.dbValue,
      'notes': payment.notes.trim(),
    };
    final id = payment.id;
    if (id == null) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
      return _db.insert('payments', values);
    }
    await _db.update('payments', values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<Payment?> getPayment(int id) async {
    final rows = await _db.query('payments', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return Payment(
      id: r['id'] as int,
      karigarId: r['karigar_id'] as int,
      lotId: r['lot_id'] as int?,
      date: Dates.fromDb(r['pay_date'] as String),
      amountPaise: r['amount_paise'] as int,
      mode: PaymentMode.fromDb(r['mode'] as String),
      notes: r['notes'] as String,
    );
  }

  Future<void> deletePayment(int id) async {
    await _db.delete('payments', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Penalty and bonus ------------------------------------------------

  Future<int> saveAdjustment(Adjustment adjustment) async {
    if (adjustment.amountPaise <= 0) {
      throw ArgumentError.value(adjustment.amountPaise, 'amountPaise', 'must be above 0');
    }
    final values = <String, Object?>{
      'karigar_id': adjustment.karigarId,
      'lot_id': adjustment.lotId,
      'adj_date': Dates.toDb(adjustment.date),
      'kind': adjustment.kind.dbValue,
      'amount_paise': adjustment.amountPaise,
      'reason': adjustment.reason.trim(),
    };
    final id = adjustment.id;
    if (id == null) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
      return _db.insert('adjustments', values);
    }
    await _db.update('adjustments', values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<Adjustment?> getAdjustment(int id) async {
    final rows = await _db.query('adjustments', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return Adjustment(
      id: r['id'] as int,
      karigarId: r['karigar_id'] as int,
      lotId: r['lot_id'] as int?,
      date: Dates.fromDb(r['adj_date'] as String),
      kind: AdjustmentKind.fromDb(r['kind'] as String),
      amountPaise: r['amount_paise'] as int,
      reason: r['reason'] as String,
    );
  }

  Future<void> deleteAdjustment(int id) async {
    await _db.delete('adjustments', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Khata ------------------------------------------------------------

  /// The khata of one karigar, oldest line first, each with the balance right
  /// after it. The last line's balance equals her balance in the karigar list.
  Future<List<LedgerEntry>> ledger(int karigarId) async {
    final entries = <LedgerEntry>[];

    // One "earned" line per receipt that has good pieces.
    final earned = await _db.rawQuery('''
      SELECT r.id AS id, r.receipt_date AS day, r.created_at AS created,
             l.id AS lot_id, l.bill_no AS bill_no,
             SUM(rl.good_qty * li.rate_paise) AS amount,
             SUM(rl.good_qty) AS good
      FROM receipts r
      JOIN lots l ON l.id = r.lot_id
      JOIN receipt_lines rl ON rl.receipt_id = r.id
      JOIN lot_items li ON li.id = rl.lot_item_id
      WHERE l.karigar_id = ?
      GROUP BY r.id
      HAVING amount > 0
    ''', [karigarId]);
    for (final r in earned) {
      entries.add(
        LedgerEntry(
          kind: LedgerKind.earned,
          sourceId: r['id'] as int,
          date: Dates.fromDb(r['day'] as String),
          createdAt: r['created'] as int,
          signedPaise: r['amount'] as int,
          lotId: r['lot_id'] as int,
          billNo: r['bill_no'] as String,
          goodQty: r['good'] as int,
        ),
      );
    }

    final payments = await _db.rawQuery('''
      SELECT p.*, l.bill_no AS bill_no
      FROM payments p LEFT JOIN lots l ON l.id = p.lot_id
      WHERE p.karigar_id = ?
    ''', [karigarId]);
    for (final r in payments) {
      entries.add(
        LedgerEntry(
          kind: LedgerKind.payment,
          sourceId: r['id'] as int,
          date: Dates.fromDb(r['pay_date'] as String),
          createdAt: r['created_at'] as int,
          signedPaise: -(r['amount_paise'] as int),
          lotId: r['lot_id'] as int?,
          billNo: r['bill_no'] as String?,
          text: r['notes'] as String,
          mode: PaymentMode.fromDb(r['mode'] as String),
        ),
      );
    }

    final adjustments = await _db.rawQuery('''
      SELECT a.*, l.bill_no AS bill_no
      FROM adjustments a LEFT JOIN lots l ON l.id = a.lot_id
      WHERE a.karigar_id = ?
    ''', [karigarId]);
    for (final r in adjustments) {
      final penalty = r['kind'] == AdjustmentKind.penalty.dbValue;
      final amount = r['amount_paise'] as int;
      entries.add(
        LedgerEntry(
          kind: penalty ? LedgerKind.penalty : LedgerKind.bonus,
          sourceId: r['id'] as int,
          date: Dates.fromDb(r['adj_date'] as String),
          createdAt: r['created_at'] as int,
          signedPaise: penalty ? -amount : amount,
          lotId: r['lot_id'] as int?,
          billNo: r['bill_no'] as String?,
          text: r['reason'] as String,
        ),
      );
    }

    entries.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      final byCreated = a.createdAt.compareTo(b.createdAt);
      if (byCreated != 0) return byCreated;
      final byKind = a.kind.index.compareTo(b.kind.index);
      if (byKind != 0) return byKind;
      return a.sourceId.compareTo(b.sourceId);
    });

    var balance = 0;
    return [
      for (final e in entries) e.withBalance(balance += e.signedPaise),
    ];
  }
}
