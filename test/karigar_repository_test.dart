import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KarigarRepository repo;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = KarigarRepository(db);
  });

  tearDown(() async => db.close());

  /// Gives [karigarId] one lot with a single item line: [qty] pieces at
  /// [ratePaise] each. Returns the lot item id.
  Future<int> addLot(int karigarId, {int qty = 50, int ratePaise = 10000}) async {
    final lotId = await db.insert('lots', {
      'karigar_id': karigarId,
      'bill_no': '1',
      'issue_date': '2026-12-01',
      'created_at': 0,
    });
    return db.insert('lot_items', {
      'lot_id': lotId,
      'name': 'Clutch',
      'qty_issued': qty,
      'rate_paise': ratePaise,
    });
  }

  Future<void> receive(int lotItemId, {int good = 0, int repair = 0, int waste = 0}) async {
    final lotId = (await db.query('lot_items', where: 'id = ?', whereArgs: [lotItemId]))
        .first['lot_id'] as int;
    final receiptId = await db.insert('receipts', {
      'lot_id': lotId,
      'receipt_date': '2026-12-05',
      'created_at': 0,
    });
    await db.insert('receipt_lines', {
      'receipt_id': receiptId,
      'lot_item_id': lotItemId,
      'good_qty': good,
      'repair_qty': repair,
      'waste_qty': waste,
    });
  }

  test('new karigar is active with zero balance', () async {
    final id = await repo.save(const Karigar(name: ' Meena ', area: 'Unjha'));
    final s = (await repo.summary(id))!;
    expect(s.karigar.name, 'Meena');
    expect(s.karigar.isActive, isTrue);
    expect(s.balancePaise, 0);
    expect(s.lotCount, 0);
  });

  test('editing keeps the same id', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    final saved = (await repo.summary(id))!.karigar;
    await repo.save(saved.copyWith(phone: '9876543210'));
    final all = await repo.summaries();
    expect(all, hasLength(1));
    expect(all.single.karigar.phone, '9876543210');
  });

  test('only good pieces are paid; repair and waste are not', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    final item = await addLot(id, qty: 50, ratePaise: 10000);
    await receive(item, good: 40, repair: 5, waste: 2);
    final s = (await repo.summary(id))!;
    expect(s.earnedPaise, 40 * 10000);
    expect(s.balancePaise, 40 * 10000);
    expect(s.lotCount, 1);
  });

  test('partial receipts on different days add up', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    final item = await addLot(id, qty: 500, ratePaise: 10000);
    await receive(item, good: 250);
    await receive(item, good: 100);
    expect((await repo.summary(id))!.earnedPaise, 350 * 10000);
  });

  test('advance larger than earnings gives a negative balance', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    final item = await addLot(id, qty: 30, ratePaise: 10000); // Rs 3000
    await receive(item, good: 30);
    await db.insert('payments', {
      'karigar_id': id,
      'pay_date': '2026-12-02',
      'amount_paise': 500000, // Rs 5000
      'created_at': 0,
    });
    final s = (await repo.summary(id))!;
    expect(s.balancePaise, -200000); // Rs 2000 advance stays with her
  });

  test('advance is adjusted against the next lot', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    final first = await addLot(id, qty: 30, ratePaise: 10000); // Rs 3000
    await receive(first, good: 30);
    await db.insert('payments', {
      'karigar_id': id,
      'pay_date': '2026-12-02',
      'amount_paise': 500000,
      'created_at': 0,
    });
    final second = await addLot(id, qty: 30, ratePaise: 10000); // Rs 3000 more
    await receive(second, good: 30);
    // Earned 6000, paid 5000: only Rs 1000 is left to pay.
    expect((await repo.summary(id))!.balancePaise, 100000);
  });

  test('penalty lowers and bonus raises the balance', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    final item = await addLot(id, qty: 10, ratePaise: 10000);
    await receive(item, good: 10); // Rs 1000
    await db.insert('adjustments', {
      'karigar_id': id,
      'adj_date': '2026-12-06',
      'kind': 'penalty',
      'amount_paise': 20000,
      'created_at': 0,
    });
    await db.insert('adjustments', {
      'karigar_id': id,
      'adj_date': '2026-12-06',
      'kind': 'bonus',
      'amount_paise': 5000,
      'created_at': 0,
    });
    expect((await repo.summary(id))!.balancePaise, 100000 - 20000 + 5000);
  });

  test('balances of two karigars never mix', () async {
    final a = await repo.save(const Karigar(name: 'Asha'));
    final b = await repo.save(const Karigar(name: 'Bina'));
    final itemA = await addLot(a, qty: 10, ratePaise: 10000);
    await receive(itemA, good: 10);
    expect((await repo.summary(a))!.balancePaise, 100000);
    expect((await repo.summary(b))!.balancePaise, 0);
  });

  test('list shows active first, then sorted by name', () async {
    await repo.save(const Karigar(name: 'Zeba'));
    await repo.save(const Karigar(name: 'asha'));
    await repo.save(const Karigar(name: 'Bina', isActive: false));
    final names = (await repo.summaries()).map((s) => s.karigar.name).toList();
    expect(names, ['asha', 'Zeba', 'Bina']);
  });

  test('delete works without history, is refused with history', () async {
    final free = await repo.save(const Karigar(name: 'Free'));
    await repo.delete(free);
    expect(await repo.summary(free), isNull);

    final busy = await repo.save(const Karigar(name: 'Busy'));
    await addLot(busy);
    await expectLater(
      repo.delete(busy),
      throwsA(isA<KarigarHasRecordsException>()),
    );
    expect(await repo.summary(busy), isNotNull);
  });

  test('setActive switches the flag', () async {
    final id = await repo.save(const Karigar(name: 'Meena'));
    await repo.setActive(id, false);
    expect((await repo.summary(id))!.karigar.isActive, isFalse);
  });
}
