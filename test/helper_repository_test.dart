import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/helper.dart';
import 'package:purse_manager/data/helper_repository.dart';
import 'package:purse_manager/data/ledger.dart';
import 'package:purse_manager/pdf/helper_slip_pdf.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late HelperRepository repo;
  late int ramesh;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    repo = HelperRepository(db);
    // Rs 60 an hour.
    ramesh = await repo.save(const Helper(name: 'Ramesh', phone: '9000000001', ratePerHourPaise: 6000));
  });

  tearDown(() async => db.close());

  HelperDay day(DateTime date, {double hours = 8, double overtime = 0, int rate = 6000}) =>
      HelperDay(helperId: ramesh, date: date, hours: hours, overtimeHours: overtime, ratePaise: rate);

  HelperPayment pay(int paise, DateTime date, {PaymentMode mode = PaymentMode.cash}) =>
      HelperPayment(helperId: ramesh, date: date, amountPaise: paise, mode: mode);

  group('money', () {
    test('hours become rupees from whole minutes', () {
      expect(day(DateTime(2026, 12, 1), hours: 8).earnedPaise, 48000);
      // 8 normal + 2 overtime hours at the same rate.
      expect(day(DateTime(2026, 12, 1), hours: 8, overtime: 2).earnedPaise, 60000);
      // 7.5 hours at Rs 60 = Rs 450.
      expect(day(DateTime(2026, 12, 1), hours: 7.5).earnedPaise, 45000);
      // 0.1 hour is 6 minutes: Rs 6.
      expect(day(DateTime(2026, 12, 1), hours: 0.1).earnedPaise, 600);
    });

    test('rounds to the nearest paisa', () {
      // 1 minute at Rs 100.50 an hour = 167.5 paise -> 168.
      expect(HelperMoney.earned(1, 10050), 168);
      expect(HelperMoney.earned(60, 10050), 10050);
      expect(HelperMoney.earned(0, 10050), 0);
    });
  });

  group('helpers', () {
    test('save and list, ordered by name', () async {
      await repo.save(const Helper(name: 'anita', ratePerHourPaise: 5000));
      final list = await repo.summaries();
      expect(list.map((s) => s.helper.name), ['anita', 'Ramesh']);
      expect(list.last.helper.ratePerHourPaise, 6000);
      expect(list.first.balancePaise, 0);
    });

    test('change details and make inactive', () async {
      await repo.save(const Helper(id: 1, name: 'Ramesh K', ratePerHourPaise: 7000, notes: 'godown'));
      await repo.setActive(ramesh, false);
      final h = (await repo.summary(ramesh))!.helper;
      expect(h.name, 'Ramesh K');
      expect(h.ratePerHourPaise, 7000);
      expect(h.notes, 'godown');
      expect(h.isActive, isFalse);
    });

    test('a helper without records can be deleted, with records not', () async {
      final spare = await repo.save(const Helper(name: 'Spare', ratePerHourPaise: 5000));
      await repo.delete(spare);
      expect(await repo.summary(spare), isNull);

      await repo.saveDay(day(DateTime(2026, 12, 1)));
      expect(() => repo.delete(ramesh), throwsA(isA<HelperHasRecordsException>()));
      expect(await repo.summary(ramesh), isNotNull);
    });
  });

  group('hours', () {
    test('save, read back, change and delete a day', () async {
      final id = await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8, overtime: 1));
      final d = (await repo.dayOn(ramesh, DateTime(2026, 12, 1)))!;
      expect(d.id, id);
      expect([d.hours, d.overtimeHours, d.ratePaise], [8, 1, 6000]);

      await repo.saveDay(HelperDay(id: id, helperId: ramesh, date: DateTime(2026, 12, 1), hours: 6, ratePaise: 6000));
      expect((await repo.dayOn(ramesh, DateTime(2026, 12, 1)))!.hours, 6);

      await repo.deleteDay(id);
      expect(await repo.dayOn(ramesh, DateTime(2026, 12, 1)), isNull);
    });

    test('one entry per day: a second save on the same day replaces the first', () async {
      await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8));
      await repo.saveDay(day(DateTime(2026, 12, 1), hours: 5));
      final s = (await repo.summary(ramesh))!;
      expect(s.minutes, 5 * 60);
      expect(s.earnedPaise, 30000);
    });

    test('moving an entry onto a day that already has one keeps a single entry', () async {
      final a = await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8));
      await repo.saveDay(day(DateTime(2026, 12, 2), hours: 4));
      await repo.saveDay(HelperDay(id: a, helperId: ramesh, date: DateTime(2026, 12, 2), hours: 6, ratePaise: 6000));
      final entries = await repo.ledger(ramesh);
      expect(entries, hasLength(1));
      expect(entries.single.hours, 6);
    });

    test('empty or impossible hours are refused', () async {
      expect(() => repo.saveDay(day(DateTime(2026, 12, 1), hours: 0)), throwsArgumentError);
      expect(() => repo.saveDay(day(DateTime(2026, 12, 1), hours: 20, overtime: 5)), throwsArgumentError);
      expect(() => repo.saveDay(day(DateTime(2026, 12, 1), hours: -1)), throwsArgumentError);
    });

    test('a rate change does not rewrite old days', () async {
      await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8)); // at Rs 60
      await repo.save(const Helper(id: 1, name: 'Ramesh', ratePerHourPaise: 8000));
      await repo.saveDay(day(DateTime(2026, 12, 2), hours: 8, rate: 8000));
      final entries = await repo.ledger(ramesh);
      expect(entries.map((e) => e.signedPaise), [48000, 64000]);
    });
  });

  group('payments', () {
    test('save, read back, change and delete', () async {
      final id = await repo.savePayment(
        HelperPayment(helperId: ramesh, date: DateTime(2026, 12, 5), amountPaise: 100000, mode: PaymentMode.upi, notes: ' week 1 '),
      );
      final p = (await repo.getPayment(id))!;
      expect([p.amountPaise, p.mode, p.notes], [100000, PaymentMode.upi, 'week 1']);

      await repo.savePayment(HelperPayment(id: id, helperId: ramesh, date: DateTime(2026, 12, 6), amountPaise: 50000));
      expect((await repo.getPayment(id))!.amountPaise, 50000);

      await repo.deletePayment(id);
      expect(await repo.getPayment(id), isNull);
    });

    test('zero or negative amounts are refused', () {
      expect(() => repo.savePayment(pay(0, DateTime(2026, 12, 5))), throwsArgumentError);
      expect(() => repo.savePayment(pay(-5, DateTime(2026, 12, 5))), throwsArgumentError);
    });
  });

  group('account', () {
    test('balance = earned - paid; an advance shows as minus', () async {
      await repo.savePayment(pay(100000, DateTime(2026, 12, 1))); // advance Rs 1,000
      var s = (await repo.summary(ramesh))!;
      expect(s.balancePaise, -100000);

      await repo.saveDay(day(DateTime(2026, 12, 2), hours: 8)); // Rs 480
      await repo.saveDay(day(DateTime(2026, 12, 3), hours: 8, overtime: 2)); // Rs 600
      s = (await repo.summary(ramesh))!;
      expect(s.earnedPaise, 108000);
      expect(s.paidPaise, 100000);
      expect(s.balancePaise, 8000);
      expect(s.totalHours, 18);
    });

    test('ledger lists days and payments with a running balance', () async {
      await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8)); // +480
      await repo.savePayment(pay(30000, DateTime(2026, 12, 2))); // -300
      await repo.saveDay(day(DateTime(2026, 12, 3), hours: 4)); // +240
      final list = await repo.ledger(ramesh);
      expect(list.map((e) => e.kind), [HelperEntryKind.work, HelperEntryKind.payment, HelperEntryKind.work]);
      expect(list.map((e) => e.signedPaise), [48000, -30000, 24000]);
      expect(list.map((e) => e.balanceAfter), [48000, 18000, 42000]);
      expect(list.last.balanceAfter, (await repo.summary(ramesh))!.balancePaise);
    });

    test('helpers never mix', () async {
      final other = await repo.save(const Helper(name: 'Other', ratePerHourPaise: 5000));
      await repo.saveDay(day(DateTime(2026, 12, 1)));
      await repo.savePayment(HelperPayment(helperId: other, date: DateTime(2026, 12, 1), amountPaise: 9900));
      expect((await repo.ledger(ramesh)), hasLength(1));
      expect((await repo.ledger(other)).single.signedPaise, -9900);
    });
  });

  group('slip', () {
    test('does not exist for an unknown helper', () async {
      expect(await repo.slip(999, DateTime(2026, 12, 1), DateTime(2026, 12, 7)), isNull);
    });

    test('covers the range, with balance before and after', () async {
      await repo.saveDay(day(DateTime(2026, 11, 30), hours: 8)); // before: +480
      await repo.savePayment(pay(10000, DateTime(2026, 11, 30))); // before: -100
      await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8)); // +480
      await repo.saveDay(day(DateTime(2026, 12, 2), hours: 8, overtime: 2)); // +600
      await repo.savePayment(pay(50000, DateTime(2026, 12, 3), mode: PaymentMode.upi)); // -500
      await repo.saveDay(day(DateTime(2026, 12, 9), hours: 8)); // after the range

      final slip = (await repo.slip(ramesh, DateTime(2026, 12, 1), DateTime(2026, 12, 7), today: DateTime(2026, 12, 8)))!;
      expect(slip.helperName, 'Ramesh');
      expect(slip.shop.name, 'Gayatri Handicraft');
      expect(slip.days.map((d) => d.date), [DateTime(2026, 12, 1), DateTime(2026, 12, 2)]);
      expect(slip.payments, hasLength(1));
      expect(slip.payments.single.mode, PaymentMode.upi);

      expect(slip.previousBalancePaise, 38000);
      expect(slip.earnedPaise, 108000);
      expect(slip.paidPaise, 50000);
      expect(slip.balancePaise, 96000);
      expect(slip.previousBalancePaise + slip.earnedPaise - slip.paidPaise, slip.balancePaise);
      expect(slip.totalHours, 18);
      expect(slip.fileName, 'Helper-Ramesh-2026-12-01_2026-12-07.pdf');
    });

    test('dates given the wrong way round are fixed', () async {
      await repo.saveDay(day(DateTime(2026, 12, 2)));
      final slip = (await repo.slip(ramesh, DateTime(2026, 12, 7), DateTime(2026, 12, 1)))!;
      expect(slip.from, DateTime(2026, 12, 1));
      expect(slip.to, DateTime(2026, 12, 7));
      expect(slip.days, hasLength(1));
    });

    test('a range with nothing in it still shows the balance', () async {
      await repo.savePayment(pay(10000, DateTime(2026, 11, 1)));
      final slip = (await repo.slip(ramesh, DateTime(2026, 12, 1), DateTime(2026, 12, 7)))!;
      expect(slip.days, isEmpty);
      expect(slip.payments, isEmpty);
      expect(slip.previousBalancePaise, -10000);
      expect(slip.balancePaise, -10000);
    });
  });
  group('slip pdf', () {
    test('a slip becomes a PDF file, with or without logo', () async {
      await repo.saveDay(day(DateTime(2026, 12, 1), hours: 8, overtime: 2));
      await repo.savePayment(pay(50000, DateTime(2026, 12, 3), mode: PaymentMode.upi));
      final slip = (await repo.slip(ramesh, DateTime(2026, 12, 1), DateTime(2026, 12, 7)))!;
      final regular = File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync();
      final bold = File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync();
      final logo = File('assets/logo.png').readAsBytesSync();

      final withLogo = await buildHelperSlipPdf(slip, englishHelperSlipLabels(), regular: regular, bold: bold, logo: logo);
      final noLogo = await buildHelperSlipPdf(slip, englishHelperSlipLabels(), regular: regular, bold: bold);
      expect(String.fromCharCodes(withLogo.sublist(0, 5)), '%PDF-');
      expect(String.fromCharCodes(noLogo.sublist(0, 5)), '%PDF-');
      expect(withLogo.length, greaterThan(5000));
      expect(noLogo.length, greaterThan(5000));
    });

    test('an empty range still makes a PDF', () async {
      final slip = (await repo.slip(ramesh, DateTime(2026, 12, 1), DateTime(2026, 12, 7)))!;
      final bytes = await buildHelperSlipPdf(
        slip,
        englishHelperSlipLabels(),
        regular: File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync(),
        bold: File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync(),
      );
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
    });
  });
}
