import 'ledger.dart';
import 'bill.dart';

/// A shop or godown worker, paid per hour.
class Helper {
  const Helper({
    this.id,
    required this.name,
    this.phone = '',
    this.ratePerHourPaise = 0,
    this.notes = '',
    this.isActive = true,
  });

  final int? id;
  final String name;
  final String phone;
  final int ratePerHourPaise;
  final String notes;
  final bool isActive;

  Helper copyWith({
    String? name,
    String? phone,
    int? ratePerHourPaise,
    String? notes,
    bool? isActive,
  }) {
    return Helper(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      ratePerHourPaise: ratePerHourPaise ?? this.ratePerHourPaise,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
    );
  }

  factory Helper.fromRow(Map<String, Object?> row) {
    return Helper(
      id: row['id'] as int,
      name: row['name'] as String,
      phone: row['phone'] as String,
      ratePerHourPaise: row['rate_per_hour_paise'] as int,
      notes: row['notes'] as String,
      isActive: (row['is_active'] as int) == 1,
    );
  }
}

/// Hours are typed as decimals (8, 8.5) but money is counted from whole
/// minutes so the same hours always give the same rupees.
class HelperMoney {
  const HelperMoney._();

  static int minutes(double hours) => (hours * 60).round();

  /// Paise for [minutes] at [ratePerHourPaise], rounded to the nearest paisa.
  static int earned(int minutes, int ratePerHourPaise) =>
      (minutes * ratePerHourPaise + 30) ~/ 60;
}

/// Hours worked by one helper on one day (overtime is paid at the same rate).
class HelperDay {
  const HelperDay({
    this.id,
    required this.helperId,
    required this.date,
    this.hours = 0,
    this.overtimeHours = 0,
    required this.ratePaise,
    this.notes = '',
  });

  final int? id;
  final int helperId;
  final DateTime date;
  final double hours;
  final double overtimeHours;

  /// Rate per hour for this day (copied from the helper when entered).
  final int ratePaise;
  final String notes;

  int get minutes => HelperMoney.minutes(hours) + HelperMoney.minutes(overtimeHours);
  double get totalHours => minutes / 60;
  int get earnedPaise => HelperMoney.earned(minutes, ratePaise);

  factory HelperDay.fromRow(Map<String, Object?> row) {
    return HelperDay(
      id: row['id'] as int,
      helperId: row['helper_id'] as int,
      date: DateTime.parse(row['work_date'] as String),
      hours: (row['hours'] as num).toDouble(),
      overtimeHours: (row['overtime_hours'] as num).toDouble(),
      ratePaise: row['rate_paise'] as int,
      notes: row['notes'] as String,
    );
  }
}

/// Money given to a helper. Can be an advance.
class HelperPayment {
  const HelperPayment({
    this.id,
    required this.helperId,
    required this.date,
    required this.amountPaise,
    this.mode = PaymentMode.cash,
    this.notes = '',
  });

  final int? id;
  final int helperId;
  final DateTime date;
  final int amountPaise;
  final PaymentMode mode;
  final String notes;
}

/// A helper with her totals. Balance > 0: owner has to pay, < 0: advance.
class HelperSummary {
  const HelperSummary({
    required this.helper,
    required this.earnedPaise,
    required this.paidPaise,
    required this.minutes,
  });

  final Helper helper;
  final int earnedPaise;
  final int paidPaise;
  final int minutes;

  int get balancePaise => earnedPaise - paidPaise;
  double get totalHours => minutes / 60;
}

enum HelperEntryKind { work, payment }

/// One line of a helper's account (a worked day or a payment).
class HelperEntry {
  const HelperEntry({
    required this.kind,
    required this.sourceId,
    required this.date,
    required this.createdAt,
    required this.signedPaise,
    this.hours = 0,
    this.overtimeHours = 0,
    this.ratePaise = 0,
    this.mode,
    this.text = '',
    this.balanceAfter = 0,
  });

  final HelperEntryKind kind;
  final int sourceId;
  final DateTime date;
  final int createdAt;

  /// Plus: owner owes more (work). Minus: owner owes less (payment).
  final int signedPaise;
  final double hours;
  final double overtimeHours;
  final int ratePaise;
  final PaymentMode? mode;
  final String text;
  final int balanceAfter;

  HelperEntry withBalance(int balance) => HelperEntry(
    kind: kind,
    sourceId: sourceId,
    date: date,
    createdAt: createdAt,
    signedPaise: signedPaise,
    hours: hours,
    overtimeHours: overtimeHours,
    ratePaise: ratePaise,
    mode: mode,
    text: text,
    balanceAfter: balance,
  );
}

/// Everything a helper's slip for a date range shows.
class HelperSlipData {
  const HelperSlipData({
    required this.shop,
    required this.helperName,
    this.helperPhone = '',
    required this.from,
    required this.to,
    required this.generatedOn,
    required this.days,
    required this.payments,
    required this.previousBalancePaise,
    required this.earnedPaise,
    required this.paidPaise,
    required this.balancePaise,
    required this.minutes,
  });

  final ShopInfo shop;
  final String helperName;
  final String helperPhone;
  final DateTime from;
  final DateTime to;
  final DateTime generatedOn;
  final List<HelperDay> days;
  final List<HelperPayment> payments;

  /// Balance at the end of the day before [from].
  final int previousBalancePaise;
  final int earnedPaise;
  final int paidPaise;

  /// Balance at the end of [to].
  final int balancePaise;
  final int minutes;

  double get totalHours => minutes / 60;

  String get fileName {
    String d(DateTime x) =>
        '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    final who = helperName.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return 'Helper-${who.isEmpty ? 'helper' : who}-${d(from)}_${d(to)}.pdf';
  }
}
