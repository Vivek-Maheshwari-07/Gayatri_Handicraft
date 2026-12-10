import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'bill.dart';
import 'karigar_repository.dart';
import 'ledger.dart';
import 'ledger_repository.dart';
import 'lot_repository.dart';
import 'receipt.dart';
import 'receipt_repository.dart';

/// Collects what a bill or a day slip shows.
class BillRepository {
  BillRepository(this._db)
    : _karigars = KarigarRepository(_db),
      _lots = LotRepository(_db),
      _receipts = ReceiptRepository(_db),
      _ledger = LedgerRepository(_db);

  final Database _db;
  final KarigarRepository _karigars;
  final LotRepository _lots;
  final ReceiptRepository _receipts;
  final LedgerRepository _ledger;

  Future<ShopInfo> shop() async {
    final rows = await _db.query('settings');
    final values = {for (final r in rows) r['key'] as String: r['value'] as String};
    return ShopInfo(
      name: (values['shop_name'] ?? '').trim().isEmpty
          ? 'Gayatri Handicraft'
          : values['shop_name']!.trim(),
      gujaratiName: (values['shop_gujarati_name'] ?? '').trim(),
      tagline: (values['shop_tagline'] ?? '').trim(),
      phone: (values['shop_phone'] ?? '').trim(),
      phone2: (values['shop_phone_2'] ?? '').trim(),
      email: (values['shop_email'] ?? '').trim(),
      address: (values['shop_address'] ?? '').trim(),
    );
  }

  /// Saves the shop address (printed on every bill).
  Future<void> saveAddress(String address) async {
    await _db.insert(
      'settings',
      {'key': 'shop_address', 'value': address.trim()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Saves the editable shop details printed on bills and slips.
  Future<void> saveDetails({
    String? name,
    String? phone,
    required String gujaratiName,
    required String tagline,
    required String phone2,
    required String email,
    required String address,
  }) async {
    final entries = <String, String>{
      if (name != null) 'shop_name': name.trim(),
      if (phone != null) 'shop_phone': phone.trim(),
      'shop_gujarati_name': gujaratiName.trim(),
      'shop_tagline': tagline.trim(),
      'shop_phone_2': phone2.trim(),
      'shop_email': email.trim(),
      'shop_address': address.trim(),
    };
    await _db.transaction((txn) async {
      for (final e in entries.entries) {
        await txn.insert(
          'settings',
          {'key': e.key, 'value': e.value},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// The bill of one lot, or null when the lot does not exist.
  Future<BillData?> forLot(int lotId, {DateTime? today}) async {
    final lot = await _lots.get(lotId);
    if (lot == null) return null;
    final summary = await _karigars.summary(lot.karigarId);
    if (summary == null) return null;
    final ledger = await _ledger.ledger(lot.karigarId);
    final receipts = await _receipts.forLot(lotId);

    final mine = ledger.where((e) => e.lotId == lotId).toList();
    final net = mine.fold<int>(0, (s, e) => s + e.signedPaise);
    final balance = ledger.isEmpty ? 0 : ledger.last.balanceAfter;

    final items = [
      for (final i in lot.items)
        BillItemRow(
          title: _title(i.name, i.variety, i.size),
          category: i.category,
          qtyIssued: i.qtyIssued,
          ratePaise: i.ratePaise,
          good: i.goodQty,
          repair: i.repairQty,
          waste: i.wasteQty,
          pending: i.pendingQty,
          earnedPaise: i.earnedPaise,
        ),
    ];

    return BillData(
      kind: BillKind.lot,
      shop: await shop(),
      karigarName: summary.karigar.name,
      karigarPhone: summary.karigar.phone,
      karigarArea: summary.karigar.area,
      generatedOn: today ?? Dates.today(),
      billNo: lot.billNo,
      issueDate: lot.issueDate,
      dueDate: lot.dueDate,
      rawMaterialPaise: lot.rawMaterialPaise,
      notes: lot.notes,
      items: items,
      // Oldest receipt first on paper.
      receipts: [
        for (final r in receipts.reversed) _receiptRow(r, lot.billNo),
      ],
      moneyRows: _moneyRows(mine),
      previousBalancePaise: balance - net,
      earnedPaise: _sum(mine, LedgerKind.earned),
      paidPaise: -_sum(mine, LedgerKind.payment),
      adjustmentPaise: _sum(mine, LedgerKind.bonus) + _sum(mine, LedgerKind.penalty),
      balancePaise: balance,
    );
  }

  /// One day of a karigar's khata: what she handed in, what was paid, penalties
  /// and bonuses of that day, and her balance before and after.
  Future<BillData?> forDay(int karigarId, DateTime day, {DateTime? today}) async {
    final summary = await _karigars.summary(karigarId);
    if (summary == null) return null;
    final ledger = await _ledger.ledger(karigarId);

    final onDay = ledger.where((e) => e.date == day).toList();
    final before = ledger.where((e) => e.date.isBefore(day)).toList();
    final upToDay = ledger.where((e) => !e.date.isAfter(day)).toList();
    final previous = before.isEmpty ? 0 : before.last.balanceAfter;
    final balance = upToDay.isEmpty ? 0 : upToDay.last.balanceAfter;

    final lotRows = await _db.query(
      'lots',
      columns: ['id', 'bill_no'],
      where: 'karigar_id = ?',
      whereArgs: [karigarId],
    );
    final billNoOf = {for (final r in lotRows) r['id'] as int: r['bill_no'] as String};

    final receiptRows = await _db.rawQuery(
      '''
      SELECT r.id FROM receipts r JOIN lots l ON l.id = r.lot_id
      WHERE l.karigar_id = ? AND r.receipt_date = ?
      ORDER BY r.id
      ''',
      [karigarId, Dates.toDb(day)],
    );
    final receipts = <BillReceipt>[];
    for (final row in receiptRows) {
      final receipt = await _receipts.get(row['id'] as int);
      if (receipt == null) continue;
      receipts.add(_receiptRow(receipt, billNoOf[receipt.lotId] ?? ''));
    }

    return BillData(
      kind: BillKind.day,
      shop: await shop(),
      karigarName: summary.karigar.name,
      karigarPhone: summary.karigar.phone,
      karigarArea: summary.karigar.area,
      generatedOn: today ?? Dates.today(),
      day: day,
      receipts: receipts,
      moneyRows: _moneyRows(onDay),
      previousBalancePaise: previous,
      earnedPaise: _sum(onDay, LedgerKind.earned),
      paidPaise: -_sum(onDay, LedgerKind.payment),
      adjustmentPaise: _sum(onDay, LedgerKind.bonus) + _sum(onDay, LedgerKind.penalty),
      balancePaise: balance,
    );
  }

  static int _sum(List<LedgerEntry> list, LedgerKind kind) =>
      list.where((e) => e.kind == kind).fold(0, (s, e) => s + e.signedPaise);

  static List<BillMoneyRow> _moneyRows(List<LedgerEntry> entries) {
    return [
      for (final e in entries)
        if (e.kind != LedgerKind.earned)
          BillMoneyRow(
            kind: switch (e.kind) {
              LedgerKind.payment => BillMoneyKind.payment,
              LedgerKind.penalty => BillMoneyKind.penalty,
              _ => BillMoneyKind.bonus,
            },
            date: e.date,
            signedPaise: e.signedPaise,
            billNo: e.billNo,
            text: e.text,
            upi: e.mode == PaymentMode.upi,
          ),
    ];
  }

  static BillReceipt _receiptRow(Receipt r, String billNo) {
    return BillReceipt(
      date: r.date,
      billNo: billNo,
      notes: r.notes,
      lines: [
        for (final l in r.lines)
          BillReceiptLine(
            title: l.itemTitle,
            good: l.goodQty,
            repair: l.repairQty,
            waste: l.wasteQty,
            reason: l.defectReason,
            ratePaise: l.ratePaise,
          ),
      ],
    );
  }

  static String _title(String name, String variety, String size) {
    return [name, variety, size].map((s) => s.trim()).where((s) => s.isNotEmpty).join(' • ');
  }
}
