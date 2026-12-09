import 'package:flutter/foundation.dart';

import '../data/ledger.dart';
import '../data/ledger_repository.dart';

/// Payments, penalties, bonuses and the khata of a karigar. [onChanged] lets
/// the karigar list refresh its balances after every change.
class LedgerStore extends ChangeNotifier {
  LedgerStore(this._repository, {this.onChanged});

  final LedgerRepository _repository;
  final Future<void> Function()? onChanged;

  int _version = 0;

  /// Goes up with every change so open screens know to reload.
  int get version => _version;

  Future<List<LedgerEntry>> ledger(int karigarId) => _repository.ledger(karigarId);

  Future<Payment?> getPayment(int id) => _repository.getPayment(id);

  Future<Adjustment?> getAdjustment(int id) => _repository.getAdjustment(id);

  Future<void> savePayment(Payment payment) async {
    await _repository.savePayment(payment);
    await _changed();
  }

  Future<void> deletePayment(int id) async {
    await _repository.deletePayment(id);
    await _changed();
  }

  Future<void> saveAdjustment(Adjustment adjustment) async {
    await _repository.saveAdjustment(adjustment);
    await _changed();
  }

  Future<void> deleteAdjustment(int id) async {
    await _repository.deleteAdjustment(id);
    await _changed();
  }

  Future<void> _changed() async {
    _version++;
    notifyListeners();
    await onChanged?.call();
  }
}
