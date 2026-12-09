enum PaymentMode {
  cash('cash'),
  upi('upi');

  const PaymentMode(this.dbValue);

  final String dbValue;

  static PaymentMode fromDb(String value) =>
      PaymentMode.values.firstWhere((m) => m.dbValue == value, orElse: () => PaymentMode.cash);
}

enum AdjustmentKind {
  /// Reduces what the owner owes the karigar.
  penalty('penalty'),

  /// Increases what the owner owes the karigar.
  bonus('bonus');

  const AdjustmentKind(this.dbValue);

  final String dbValue;

  static AdjustmentKind fromDb(String value) => AdjustmentKind.values.firstWhere(
    (k) => k.dbValue == value,
    orElse: () => AdjustmentKind.penalty,
  );
}

/// Money given to a karigar. Can be an advance (more than she has earned).
class Payment {
  const Payment({
    this.id,
    required this.karigarId,
    this.lotId,
    required this.date,
    required this.amountPaise,
    this.mode = PaymentMode.cash,
    this.notes = '',
  });

  final int? id;
  final int karigarId;

  /// Optional link to a bill (lot). The money still goes to her one khata.
  final int? lotId;
  final DateTime date;
  final int amountPaise;
  final PaymentMode mode;
  final String notes;
}

/// A penalty (deducted) or a bonus (added), always with a reason.
class Adjustment {
  const Adjustment({
    this.id,
    required this.karigarId,
    this.lotId,
    required this.date,
    required this.kind,
    required this.amountPaise,
    this.reason = '',
  });

  final int? id;
  final int karigarId;
  final int? lotId;
  final DateTime date;
  final AdjustmentKind kind;
  final int amountPaise;
  final String reason;
}

enum LedgerKind { earned, payment, penalty, bonus }

/// One line of a karigar's khata.
///
/// [signedPaise] is how much the entry changes the balance:
/// positive = the owner owes her more (earnings, bonus),
/// negative = the owner owes her less (payment, penalty).
class LedgerEntry {
  const LedgerEntry({
    required this.kind,
    required this.sourceId,
    required this.date,
    required this.createdAt,
    required this.signedPaise,
    this.lotId,
    this.billNo,
    this.text = '',
    this.goodQty = 0,
    this.mode,
    this.balanceAfter = 0,
  });

  final LedgerKind kind;

  /// Id of the receipt (earned), payment or adjustment this line comes from.
  final int sourceId;
  final DateTime date;
  final int createdAt;
  final int signedPaise;
  final int? lotId;
  final String? billNo;

  /// Reason (penalty, bonus) or notes (payment).
  final String text;

  /// Good pieces received (earned lines).
  final int goodQty;
  final PaymentMode? mode;

  /// Balance of the karigar right after this line:
  /// > 0 owner has to pay, < 0 advance, 0 settled.
  final int balanceAfter;

  LedgerEntry withBalance(int balance) => LedgerEntry(
    kind: kind,
    sourceId: sourceId,
    date: date,
    createdAt: createdAt,
    signedPaise: signedPaise,
    lotId: lotId,
    billNo: billNo,
    text: text,
    goodQty: goodQty,
    mode: mode,
    balanceAfter: balance,
  );
}
