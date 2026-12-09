/// What one karigar did in a period.
class KarigarPeriodRow {
  const KarigarPeriodRow({
    required this.karigarId,
    required this.name,
    this.goodQty = 0,
    this.repairQty = 0,
    this.wasteQty = 0,
    this.earnedPaise = 0,
    this.adjustmentPaise = 0,
    this.paidPaise = 0,
  });

  final int karigarId;
  final String name;
  final int goodQty;
  final int repairQty;
  final int wasteQty;

  /// Good pieces x rate.
  final int earnedPaise;

  /// Bonus minus penalty.
  final int adjustmentPaise;
  final int paidPaise;

  int get workPaise => earnedPaise + adjustmentPaise;
}

/// What one helper did in a period.
class HelperPeriodRow {
  const HelperPeriodRow({
    required this.helperId,
    required this.name,
    this.minutes = 0,
    this.earnedPaise = 0,
    this.paidPaise = 0,
  });

  final int helperId;
  final String name;
  final int minutes;
  final int earnedPaise;
  final int paidPaise;

  double get hours => minutes / 60;
}

/// Totals for a date range (both days included).
class PeriodReport {
  const PeriodReport({
    required this.from,
    required this.to,
    this.karigars = const [],
    this.helpers = const [],
  });

  final DateTime from;
  final DateTime to;
  final List<KarigarPeriodRow> karigars;
  final List<HelperPeriodRow> helpers;

  int get goodQty => karigars.fold(0, (s, r) => s + r.goodQty);
  int get repairQty => karigars.fold(0, (s, r) => s + r.repairQty);
  int get wasteQty => karigars.fold(0, (s, r) => s + r.wasteQty);
  int get karigarWorkPaise => karigars.fold(0, (s, r) => s + r.workPaise);
  int get karigarPaidPaise => karigars.fold(0, (s, r) => s + r.paidPaise);

  int get helperMinutes => helpers.fold(0, (s, r) => s + r.minutes);
  double get helperHours => helperMinutes / 60;
  int get helperEarnedPaise => helpers.fold(0, (s, r) => s + r.earnedPaise);
  int get helperPaidPaise => helpers.fold(0, (s, r) => s + r.paidPaise);

  /// Cost of the work done in the period (karigars and helpers).
  int get workCostPaise => karigarWorkPaise + helperEarnedPaise;

  /// Money that left the owner's hand in the period.
  int get paidPaise => karigarPaidPaise + helperPaidPaise;

  bool get isEmpty => karigars.isEmpty && helpers.isEmpty;
}

/// A lot whose due date has passed with pieces still to come.
class LateLot {
  const LateLot({
    required this.lotId,
    required this.karigarId,
    required this.karigarName,
    required this.billNo,
    required this.dueDate,
    required this.pending,
  });

  final int lotId;
  final int karigarId;
  final String karigarName;
  final String billNo;
  final DateTime dueDate;
  final int pending;
}

/// Numbers for the Home screen that are not already in a store.
class DashboardData {
  const DashboardData({
    this.openLots = 0,
    this.pendingPieces = 0,
    this.lateCount = 0,
    this.lateLots = const [],
    this.receivedToday = 0,
    this.lastBackup,
    this.hasData = false,
  });

  /// Lots that still have pieces to come.
  final int openLots;
  final int pendingPieces;

  /// All late lots; [lateLots] holds only the most overdue few.
  final int lateCount;
  final List<LateLot> lateLots;

  /// Good + repair + waste pieces that came back today.
  final int receivedToday;
  final DateTime? lastBackup;

  /// Any karigar or helper exists (so a backup reminder makes sense).
  final bool hasData;
}
