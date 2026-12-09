/// A woman who makes purses, kurtis or coat suits outside the shop.
class Karigar {
  const Karigar({
    this.id,
    required this.name,
    this.phone = '',
    this.area = '',
    this.notes = '',
    this.isActive = true,
  });

  final int? id;
  final String name;
  final String phone;
  final String area;
  final String notes;
  final bool isActive;

  Karigar copyWith({
    String? name,
    String? phone,
    String? area,
    String? notes,
    bool? isActive,
  }) {
    return Karigar(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      area: area ?? this.area,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
    );
  }

  factory Karigar.fromRow(Map<String, Object?> row) {
    return Karigar(
      id: row['id'] as int,
      name: row['name'] as String,
      phone: row['phone'] as String,
      area: row['area'] as String,
      notes: row['notes'] as String,
      isActive: (row['is_active'] as int) == 1,
    );
  }
}

/// A karigar together with the numbers shown in the list.
class KarigarSummary {
  const KarigarSummary({
    required this.karigar,
    required this.earnedPaise,
    required this.paidPaise,
    required this.adjustmentPaise,
    required this.lotCount,
  });

  final Karigar karigar;

  /// Good pieces received x rate, over all lots.
  final int earnedPaise;

  /// All payments made, including advances.
  final int paidPaise;

  /// Bonus minus penalty.
  final int adjustmentPaise;

  final int lotCount;

  /// > 0: owner has to pay. < 0: advance with the karigar. 0: settled.
  int get balancePaise => earnedPaise + adjustmentPaise - paidPaise;

  factory KarigarSummary.fromRow(Map<String, Object?> row) {
    return KarigarSummary(
      karigar: Karigar.fromRow(row),
      earnedPaise: row['earned'] as int,
      paidPaise: row['paid'] as int,
      adjustmentPaise: row['adjust'] as int,
      lotCount: row['lot_count'] as int,
    );
  }
}
