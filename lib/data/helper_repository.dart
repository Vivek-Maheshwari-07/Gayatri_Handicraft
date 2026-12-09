import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'bill_repository.dart';
import 'helper.dart';
import 'ledger.dart';

/// Thrown when a helper that has hours or payments is deleted.
class HelperHasRecordsException implements Exception {
  const HelperHasRecordsException();
}

class HelperRepository {
  HelperRepository(this._db);

  final Database _db;

  // ---- Helpers ----------------------------------------------------------

  Future<List<HelperSummary>> summaries() async {
    final helpers = await _db.query('helpers', orderBy: 'name COLLATE NOCASE');
    final days = await _db.query('helper_hours');
    final payments = await _db.rawQuery(
      'SELECT helper_id, SUM(amount_paise) AS total FROM helper_payments GROUP BY helper_id',
    );
    final paidBy = {for (final r in payments) r['helper_id'] as int: r['total'] as int};

    final earned = <int, int>{};
    final minutes = <int, int>{};
    for (final row in days) {
      final d = HelperDay.fromRow(row);
      earned[d.helperId] = (earned[d.helperId] ?? 0) + d.earnedPaise;
      minutes[d.helperId] = (minutes[d.helperId] ?? 0) + d.minutes;
    }

    return [
      for (final row in helpers)
        HelperSummary(
          helper: Helper.fromRow(row),
          earnedPaise: earned[row['id'] as int] ?? 0,
          paidPaise: paidBy[row['id'] as int] ?? 0,
          minutes: minutes[row['id'] as int] ?? 0,
        ),
    ];
  }

  Future<HelperSummary?> summary(int id) async {
    for (final s in await summaries()) {
      if (s.helper.id == id) return s;
    }
    return null;
  }

  /// Adds a helper, or changes one when it has an id. A new rate only applies
  /// to hours entered afterwards. Returns the id.
  Future<int> save(Helper helper) async {
    final values = <String, Object?>{
      'name': helper.name.trim(),
      'phone': helper.phone.trim(),
      'rate_per_hour_paise': helper.ratePerHourPaise,
      'notes': helper.notes.trim(),
      'is_active': helper.isActive ? 1 : 0,
    };
    final id = helper.id;
    if (id == null) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
      return _db.insert('helpers', values);
    }
    await _db.update('helpers', values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<void> setActive(int id, bool active) async {
    await _db.update('helpers', {'is_active': active ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    try {
      await _db.delete('helpers', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (e) {
      // hours and payments reference helpers with ON DELETE RESTRICT.
      if (e.toString().contains('FOREIGN KEY')) {
        throw const HelperHasRecordsException();
      }
      rethrow;
    }
  }

  // ---- Hours ------------------------------------------------------------

  /// The entry of one day, or null.
  Future<HelperDay?> dayOn(int helperId, DateTime date) async {
    final rows = await _db.query(
      'helper_hours',
      where: 'helper_id = ? AND work_date = ?',
      whereArgs: [helperId, Dates.toDb(date)],
    );
    return rows.isEmpty ? null : _dayFromRow(rows.first);
  }

  /// Saves the hours of one day. A helper has one entry per day: saving a day
  /// that already has one replaces it. Returns the id.
  Future<int> saveDay(HelperDay day) async {
    if (day.minutes <= 0) {
      throw ArgumentError('Enter some hours');
    }
    if (day.hours < 0 || day.overtimeHours < 0 || day.minutes > 24 * 60) {
      throw ArgumentError('Hours must be between 0 and 24 a day');
    }
    final values = <String, Object?>{
      'helper_id': day.helperId,
      'work_date': Dates.toDb(day.date),
      'hours': day.hours,
      'overtime_hours': day.overtimeHours,
      'rate_paise': day.ratePaise,
      'notes': day.notes.trim(),
    };
    final existing = await dayOn(day.helperId, day.date);
    final id = day.id ?? existing?.id;
    if (id == null) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
      return _db.insert('helper_hours', values);
    }
    if (existing != null && existing.id != id) {
      // Moving an entry onto a day that already has one: the older one goes.
      await _db.delete('helper_hours', where: 'id = ?', whereArgs: [existing.id]);
    }
    await _db.update('helper_hours', values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<void> deleteDay(int id) async {
    await _db.delete('helper_hours', where: 'id = ?', whereArgs: [id]);
  }

  HelperDay _dayFromRow(Map<String, Object?> row) {
    final d = HelperDay.fromRow(row);
    return HelperDay(
      id: d.id,
      helperId: d.helperId,
      date: Dates.fromDb(row['work_date'] as String),
      hours: d.hours,
      overtimeHours: d.overtimeHours,
      ratePaise: d.ratePaise,
      notes: d.notes,
    );
  }

  // ---- Payments ---------------------------------------------------------

  Future<int> savePayment(HelperPayment p) async {
    if (p.amountPaise <= 0) {
      throw ArgumentError.value(p.amountPaise, 'amountPaise', 'must be above 0');
    }
    final values = <String, Object?>{
      'helper_id': p.helperId,
      'pay_date': Dates.toDb(p.date),
      'amount_paise': p.amountPaise,
      'mode': p.mode.dbValue,
      'notes': p.notes.trim(),
    };
    final id = p.id;
    if (id == null) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
      return _db.insert('helper_payments', values);
    }
    await _db.update('helper_payments', values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<HelperPayment?> getPayment(int id) async {
    final rows = await _db.query('helper_payments', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _paymentFromRow(rows.first);
  }

  Future<void> deletePayment(int id) async {
    await _db.delete('helper_payments', where: 'id = ?', whereArgs: [id]);
  }

  HelperPayment _paymentFromRow(Map<String, Object?> r) {
    return HelperPayment(
      id: r['id'] as int,
      helperId: r['helper_id'] as int,
      date: Dates.fromDb(r['pay_date'] as String),
      amountPaise: r['amount_paise'] as int,
      mode: PaymentMode.fromDb(r['mode'] as String),
      notes: r['notes'] as String,
    );
  }

  // ---- Account ----------------------------------------------------------

  /// A helper's account, oldest line first, each with the balance after it.
  Future<List<HelperEntry>> ledger(int helperId) async {
    final entries = <HelperEntry>[];

    final dayRows = await _db.query('helper_hours', where: 'helper_id = ?', whereArgs: [helperId]);
    for (final row in dayRows) {
      final d = _dayFromRow(row);
      entries.add(
        HelperEntry(
          kind: HelperEntryKind.work,
          sourceId: d.id!,
          date: d.date,
          createdAt: row['created_at'] as int,
          signedPaise: d.earnedPaise,
          hours: d.hours,
          overtimeHours: d.overtimeHours,
          ratePaise: d.ratePaise,
          text: d.notes,
        ),
      );
    }

    final payRows = await _db.query('helper_payments', where: 'helper_id = ?', whereArgs: [helperId]);
    for (final row in payRows) {
      final p = _paymentFromRow(row);
      entries.add(
        HelperEntry(
          kind: HelperEntryKind.payment,
          sourceId: p.id!,
          date: p.date,
          createdAt: row['created_at'] as int,
          signedPaise: -p.amountPaise,
          mode: p.mode,
          text: p.notes,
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
    return [for (final e in entries) e.withBalance(balance += e.signedPaise)];
  }

  // ---- Slip -------------------------------------------------------------

  /// What a helper's slip for [from]..[to] (both days included) shows, or null
  /// when the helper does not exist.
  Future<HelperSlipData?> slip(int helperId, DateTime from, DateTime to, {DateTime? today}) async {
    final summary = await this.summary(helperId);
    if (summary == null) return null;
    final start = from.isAfter(to) ? to : from;
    final end = from.isAfter(to) ? from : to;

    final ledger = await this.ledger(helperId);
    final before = ledger.where((e) => e.date.isBefore(start)).toList();
    final upTo = ledger.where((e) => !e.date.isAfter(end)).toList();
    final inRange = ledger.where((e) => !e.date.isBefore(start) && !e.date.isAfter(end)).toList();

    final days = <HelperDay>[];
    final payments = <HelperPayment>[];
    for (final e in inRange) {
      if (e.kind == HelperEntryKind.work) {
        days.add(
          HelperDay(
            id: e.sourceId,
            helperId: helperId,
            date: e.date,
            hours: e.hours,
            overtimeHours: e.overtimeHours,
            ratePaise: e.ratePaise,
            notes: e.text,
          ),
        );
      } else {
        payments.add(
          HelperPayment(
            id: e.sourceId,
            helperId: helperId,
            date: e.date,
            amountPaise: -e.signedPaise,
            mode: e.mode ?? PaymentMode.cash,
            notes: e.text,
          ),
        );
      }
    }

    return HelperSlipData(
      shop: await BillRepository(_db).shop(),
      helperName: summary.helper.name,
      helperPhone: summary.helper.phone,
      from: start,
      to: end,
      generatedOn: today ?? Dates.today(),
      days: days,
      payments: payments,
      previousBalancePaise: before.isEmpty ? 0 : before.last.balanceAfter,
      earnedPaise: days.fold(0, (s, d) => s + d.earnedPaise),
      paidPaise: payments.fold(0, (s, p) => s + p.amountPaise),
      balancePaise: upTo.isEmpty ? 0 : upTo.last.balanceAfter,
      minutes: days.fold(0, (s, d) => s + d.minutes),
    );
  }
}
