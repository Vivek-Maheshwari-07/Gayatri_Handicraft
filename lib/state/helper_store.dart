import 'package:flutter/foundation.dart';

import '../data/helper.dart';
import '../data/helper_repository.dart';

/// Helpers, their hours and payments. Reloads the list after every change.
class HelperStore extends ChangeNotifier {
  HelperStore(this._repository);

  final HelperRepository _repository;

  List<HelperSummary> _all = const [];
  bool _showInactive = false;
  bool _loading = true;
  Object? _error;
  int _version = 0;

  bool get loading => _loading;
  Object? get error => _error;
  bool get isEmpty => _all.isEmpty;
  bool get showInactive => _showInactive;

  /// Goes up with every change so open screens know to reload.
  int get version => _version;

  List<HelperSummary> get visible =>
      _all.where((s) => _showInactive || s.helper.isActive).toList();

  int get activeCount => _all.where((s) => s.helper.isActive).length;

  /// What the owner still has to pay helpers.
  int get totalToPayPaise =>
      _all.where((s) => s.balancePaise > 0).fold(0, (sum, s) => sum + s.balancePaise);

  void setShowInactive(bool value) {
    if (value == _showInactive) return;
    _showInactive = value;
    notifyListeners();
  }

  Future<void> load() async {
    try {
      _all = await _repository.summaries();
      _error = null;
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      _version++;
      notifyListeners();
    }
  }

  HelperSummary? byId(int id) {
    for (final s in _all) {
      if (s.helper.id == id) return s;
    }
    return null;
  }

  Future<int> save(Helper helper) async {
    final id = await _repository.save(helper);
    await load();
    return id;
  }

  Future<void> setActive(int id, bool active) async {
    await _repository.setActive(id, active);
    await load();
  }

  Future<void> delete(int id) async {
    await _repository.delete(id);
    await load();
  }

  Future<List<HelperEntry>> ledger(int helperId) => _repository.ledger(helperId);

  Future<HelperDay?> dayOn(int helperId, DateTime date) => _repository.dayOn(helperId, date);

  Future<void> saveDay(HelperDay day) async {
    await _repository.saveDay(day);
    await load();
  }

  Future<void> deleteDay(int id) async {
    await _repository.deleteDay(id);
    await load();
  }

  Future<HelperPayment?> getPayment(int id) => _repository.getPayment(id);

  Future<void> savePayment(HelperPayment payment) async {
    await _repository.savePayment(payment);
    await load();
  }

  Future<void> deletePayment(int id) async {
    await _repository.deletePayment(id);
    await load();
  }
}
