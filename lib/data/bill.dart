import 'lot.dart';

/// Shop details printed at the top of every bill. Stored in the settings table.
class ShopInfo {
  const ShopInfo({
    required this.name,
    this.gujaratiName = '',
    this.tagline = '',
    this.phone = '',
    this.phone2 = '',
    this.email = '',
    this.address = '',
  });

  final String name;
  final String gujaratiName;
  final String tagline;
  final String phone;
  final String phone2;
  final String email;
  final String address;

  /// Gujarati name for the indigo box and signature; falls back to [name].
  String get displayGujaratiName =>
      gujaratiName.trim().isEmpty ? name : gujaratiName.trim();
}

enum BillKind {
  /// Everything about one lot (the bill of a lot).
  lot,

  /// One day of a karigar's khata (a slip).
  day,
}

class BillItemRow {
  const BillItemRow({
    required this.title,
    required this.category,
    required this.qtyIssued,
    required this.ratePaise,
    required this.good,
    required this.repair,
    required this.waste,
    required this.pending,
    required this.earnedPaise,
  });

  final String title;
  final ItemCategory category;
  final int qtyIssued;
  final int ratePaise;
  final int good;
  final int repair;
  final int waste;
  final int pending;
  final int earnedPaise;
}

class BillReceiptLine {
  const BillReceiptLine({
    required this.title,
    required this.good,
    required this.repair,
    required this.waste,
    required this.reason,
    required this.ratePaise,
  });

  final String title;
  final int good;
  final int repair;
  final int waste;
  final String reason;
  final int ratePaise;

  int get earnedPaise => good * ratePaise;
}

class BillReceipt {
  const BillReceipt({
    required this.date,
    required this.billNo,
    required this.lines,
    this.notes = '',
  });

  final DateTime date;
  final String billNo;
  final List<BillReceiptLine> lines;
  final String notes;

  int get earnedPaise => lines.fold(0, (s, l) => s + l.earnedPaise);
}

enum BillMoneyKind { payment, penalty, bonus }

/// A payment, penalty or bonus line on a bill.
class BillMoneyRow {
  const BillMoneyRow({
    required this.kind,
    required this.date,
    required this.signedPaise,
    this.billNo,
    this.text = '',
    this.upi = false,
  });

  final BillMoneyKind kind;
  final DateTime date;

  /// Plus = adds to what the owner owes her, minus = reduces it.
  final int signedPaise;
  final String? billNo;
  final String text;
  final bool upi;
}

/// Everything a bill or slip needs. The PDF is drawn from this.
///
/// Money: [previousBalancePaise] + [earnedPaise] + [adjustmentPaise] −
/// [paidPaise] = [balancePaise]. For a lot bill, "previous" is the rest of the
/// khata (other bills and payments not linked to this bill), so the total is
/// always the karigar's real balance.
class BillData {
  const BillData({
    required this.kind,
    required this.shop,
    required this.karigarName,
    this.karigarPhone = '',
    this.karigarArea = '',
    required this.generatedOn,
    this.billNo = '',
    this.issueDate,
    this.dueDate,
    this.rawMaterialPaise = 0,
    this.notes = '',
    this.day,
    this.items = const [],
    this.receipts = const [],
    this.moneyRows = const [],
    required this.previousBalancePaise,
    required this.earnedPaise,
    required this.paidPaise,
    required this.adjustmentPaise,
    required this.balancePaise,
  });

  final BillKind kind;
  final ShopInfo shop;
  final String karigarName;
  final String karigarPhone;
  final String karigarArea;
  final DateTime generatedOn;

  // Lot bill.
  final String billNo;
  final DateTime? issueDate;
  final DateTime? dueDate;
  final int rawMaterialPaise;
  final String notes;

  // Day slip.
  final DateTime? day;

  final List<BillItemRow> items;
  final List<BillReceipt> receipts;
  final List<BillMoneyRow> moneyRows;

  final int previousBalancePaise;
  final int earnedPaise;
  final int paidPaise;

  /// Bonus minus penalty.
  final int adjustmentPaise;
  final int balancePaise;

  /// A file name for sharing, for example `Bill-1-Meena.pdf`.
  String get fileName {
    final who = karigarName.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    final name = who.isEmpty ? 'karigar' : who;
    if (kind == BillKind.lot) {
      final no = billNo.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
      return 'Bill-${no.isEmpty ? 'lot' : no}-$name.pdf';
    }
    final d = day!;
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return 'Slip-${d.year}-$mm-$dd-$name.pdf';
  }
}
