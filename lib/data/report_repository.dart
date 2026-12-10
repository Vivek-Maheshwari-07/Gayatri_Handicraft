import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'helper.dart';
import 'report.dart';

/// Totals for the dashboard and the period report.
class ReportRepository {
  ReportRepository(this._db);

  final Database _db;

  /// Late lots first (oldest due date), at most [lateLimit] of them listed.
  Future<DashboardData> dashboard({DateTime? today, int lateLimit = 5}) async {
    final day = today ?? Dates.today();
    final rows = await _db.rawQuery('''
      SELECT l.id, l.karigar_id, k.name, l.bill_no, l.due_date,
        COALESCE((SELECT SUM(qty_issued) FROM lot_items WHERE lot_id = l.id), 0) AS issued,
        COALESCE((SELECT SUM(rl.good_qty + rl.waste_qty)
                  FROM receipt_lines rl JOIN receipts r ON r.id = rl.receipt_id
                  WHERE r.lot_id = l.id), 0) AS done
      FROM lots l JOIN karigars k ON k.id = l.karigar_id
      ORDER BY l.due_date, l.id
    ''');

    var open = 0;
    var pendingPieces = 0;
    final late = <LateLot>[];
    for (final r in rows) {
      final pending = (r['issued'] as int) - (r['done'] as int);
      if (pending <= 0) continue;
      open++;
      pendingPieces += pending;
      final due = r['due_date'] as String?;
      if (due == null) continue;
      final dueDate = Dates.fromDb(due);
      if (dueDate.isBefore(day)) {
        late.add(
          LateLot(
            lotId: r['id'] as int,
            karigarId: r['karigar_id'] as int,
            karigarName: r['name'] as String,
            billNo: r['bill_no'] as String,
            dueDate: dueDate,
            pending: pending,
          ),
        );
      }
    }

    final today0 = Dates.toDb(day);
    final recv = await _db.rawQuery('''
      SELECT COALESCE(SUM(rl.good_qty + rl.repair_qty + rl.waste_qty), 0) AS n
      FROM receipt_lines rl JOIN receipts r ON r.id = rl.receipt_id
      WHERE r.receipt_date = ?
    ''', [today0]);

    final people = await _db.rawQuery(
      'SELECT (SELECT COUNT(*) FROM karigars) + (SELECT COUNT(*) FROM helpers) AS n',
    );
    final backup = await _db.query(
      'settings',
      where: 'key IN (?, ?)',
      whereArgs: ['last_backup', 'last_online_backup'],
    );
    DateTime? latestBackup;
    for (final row in backup) {
      final raw = (row['value'] as String? ?? '').trim();
      if (raw.isEmpty) continue;
      final d = Dates.fromDb(raw);
      if (latestBackup == null || d.isAfter(latestBackup)) {
        latestBackup = d;
      }
    }

    return DashboardData(
      openLots: open,
      pendingPieces: pendingPieces,
      lateCount: late.length,
      lateLots: late.take(lateLimit).toList(),
      receivedToday: recv.first['n'] as int,
      lastBackup: latestBackup,
      hasData: (people.first['n'] as int) > 0,
    );
  }

  /// Everything that happened between [from] and [to], both days included.
  Future<PeriodReport> period(DateTime from, DateTime to) async {
    final a = Dates.toDb(from);
    final b = Dates.toDb(to);

    final names = {
      for (final r in await _db.query('karigars', columns: ['id', 'name']))
        r['id'] as int: r['name'] as String,
    };

    final received = await _db.rawQuery('''
      SELECT l.karigar_id AS id,
        SUM(rl.good_qty) AS good, SUM(rl.repair_qty) AS repair, SUM(rl.waste_qty) AS waste,
        SUM(rl.good_qty * li.rate_paise) AS earned
      FROM receipt_lines rl
        JOIN receipts rc ON rc.id = rl.receipt_id
        JOIN lots l ON l.id = rc.lot_id
        JOIN lot_items li ON li.id = rl.lot_item_id
      WHERE rc.receipt_date BETWEEN ? AND ?
      GROUP BY l.karigar_id
    ''', [a, b]);
    final paid = await _db.rawQuery('''
      SELECT karigar_id AS id, SUM(amount_paise) AS amount
      FROM payments WHERE pay_date BETWEEN ? AND ? GROUP BY karigar_id
    ''', [a, b]);
    final adjusted = await _db.rawQuery('''
      SELECT karigar_id AS id,
        SUM(CASE kind WHEN 'bonus' THEN amount_paise ELSE -amount_paise END) AS amount
      FROM adjustments WHERE adj_date BETWEEN ? AND ? GROUP BY karigar_id
    ''', [a, b]);

    final byKarigar = <int, _KarigarAcc>{};
    _KarigarAcc acc(int id) => byKarigar.putIfAbsent(id, _KarigarAcc.new);
    for (final r in received) {
      final x = acc(r['id'] as int);
      x.good = r['good'] as int;
      x.repair = r['repair'] as int;
      x.waste = r['waste'] as int;
      x.earned = r['earned'] as int;
    }
    for (final r in paid) {
      acc(r['id'] as int).paid = r['amount'] as int;
    }
    for (final r in adjusted) {
      acc(r['id'] as int).adjustment = r['amount'] as int;
    }
    final karigars = [
      for (final e in byKarigar.entries)
        KarigarPeriodRow(
          karigarId: e.key,
          name: names[e.key] ?? '',
          goodQty: e.value.good,
          repairQty: e.value.repair,
          wasteQty: e.value.waste,
          earnedPaise: e.value.earned,
          adjustmentPaise: e.value.adjustment,
          paidPaise: e.value.paid,
        ),
    ]..sort((x, y) => x.name.toLowerCase().compareTo(y.name.toLowerCase()));

    // Helpers: pay is counted day by day (rate and rounding as on the slip).
    final helperNames = {
      for (final r in await _db.query('helpers', columns: ['id', 'name']))
        r['id'] as int: r['name'] as String,
    };
    final days = await _db.query(
      'helper_hours',
      where: 'work_date BETWEEN ? AND ?',
      whereArgs: [a, b],
    );
    final helperPaid = await _db.rawQuery('''
      SELECT helper_id AS id, SUM(amount_paise) AS amount
      FROM helper_payments WHERE pay_date BETWEEN ? AND ? GROUP BY helper_id
    ''', [a, b]);

    final byHelper = <int, _HelperAcc>{};
    _HelperAcc hacc(int id) => byHelper.putIfAbsent(id, _HelperAcc.new);
    for (final row in days) {
      final day = HelperDay.fromRow(row);
      final x = hacc(day.helperId);
      x.minutes += day.minutes;
      x.earned += day.earnedPaise;
    }
    for (final r in helperPaid) {
      hacc(r['id'] as int).paid = r['amount'] as int;
    }
    final helpers = [
      for (final e in byHelper.entries)
        HelperPeriodRow(
          helperId: e.key,
          name: helperNames[e.key] ?? '',
          minutes: e.value.minutes,
          earnedPaise: e.value.earned,
          paidPaise: e.value.paid,
        ),
    ]..sort((x, y) => x.name.toLowerCase().compareTo(y.name.toLowerCase()));

    return PeriodReport(from: from, to: to, karigars: karigars, helpers: helpers);
  }
}

class _KarigarAcc {
  int good = 0;
  int repair = 0;
  int waste = 0;
  int earned = 0;
  int adjustment = 0;
  int paid = 0;
}

class _HelperAcc {
  int minutes = 0;
  int earned = 0;
  int paid = 0;
}
