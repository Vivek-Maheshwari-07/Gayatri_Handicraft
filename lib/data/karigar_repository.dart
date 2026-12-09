import 'package:sqflite/sqflite.dart';

import 'karigar.dart';

/// Thrown when a karigar cannot be deleted because lots or payments exist.
class KarigarHasRecordsException implements Exception {
  const KarigarHasRecordsException();
}

class KarigarRepository {
  KarigarRepository(this._db);

  final Database _db;

  static const String _summarySql = '''
    SELECT k.*,
      COALESCE((
        SELECT SUM(rl.good_qty * li.rate_paise)
        FROM receipt_lines rl
        JOIN lot_items li ON li.id = rl.lot_item_id
        JOIN lots l ON l.id = li.lot_id
        WHERE l.karigar_id = k.id
      ), 0) AS earned,
      COALESCE((
        SELECT SUM(p.amount_paise) FROM payments p WHERE p.karigar_id = k.id
      ), 0) AS paid,
      COALESCE((
        SELECT SUM(CASE a.kind WHEN 'penalty' THEN -a.amount_paise
                               ELSE a.amount_paise END)
        FROM adjustments a WHERE a.karigar_id = k.id
      ), 0) AS adjust,
      (SELECT COUNT(*) FROM lots l WHERE l.karigar_id = k.id) AS lot_count
    FROM karigars k
  ''';

  /// All karigars, active ones first, then by name.
  Future<List<KarigarSummary>> summaries() async {
    final rows = await _db.rawQuery(
      '$_summarySql ORDER BY k.is_active DESC, k.name COLLATE NOCASE',
    );
    return rows.map(KarigarSummary.fromRow).toList();
  }

  Future<KarigarSummary?> summary(int id) async {
    final rows = await _db.rawQuery('$_summarySql WHERE k.id = ?', [id]);
    return rows.isEmpty ? null : KarigarSummary.fromRow(rows.first);
  }

  /// Inserts when [karigar] has no id, otherwise updates. Returns the id.
  Future<int> save(Karigar karigar) async {
    final values = <String, Object?>{
      'name': karigar.name.trim(),
      'phone': karigar.phone.trim(),
      'area': karigar.area.trim(),
      'notes': karigar.notes.trim(),
      'is_active': karigar.isActive ? 1 : 0,
    };
    final id = karigar.id;
    if (id == null) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
      return _db.insert('karigars', values);
    }
    await _db.update('karigars', values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<void> setActive(int id, bool active) async {
    await _db.update(
      'karigars',
      {'is_active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes a karigar who has no history. Throws
  /// [KarigarHasRecordsException] otherwise.
  Future<void> delete(int id) async {
    try {
      await _db.delete('karigars', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (e) {
      // lots/payments/adjustments reference karigars with ON DELETE RESTRICT.
      if (e.toString().contains('FOREIGN KEY')) {
        throw const KarigarHasRecordsException();
      }
      rethrow;
    }
  }
}
