import 'package:flutter/foundation.dart';

import '../data/karigar.dart';
import '../data/karigar_repository.dart';

enum KarigarFilter { active, inactive, all }

/// Holds the karigar list for the screens and reloads it after every change.
class KarigarStore extends ChangeNotifier {
  KarigarStore(this._repository);

  final KarigarRepository _repository;

  List<KarigarSummary> _all = const [];
  KarigarFilter _filter = KarigarFilter.active;
  String _query = '';
  bool _loading = true;
  Object? _error;

  bool get loading => _loading;
  Object? get error => _error;
  KarigarFilter get filter => _filter;
  List<KarigarSummary> get all => _all;
  bool get isEmpty => _all.isEmpty;

  List<KarigarSummary> get visible {
    final q = _query.trim().toLowerCase();
    return _all.where((s) {
      final k = s.karigar;
      final statusOk = switch (_filter) {
        KarigarFilter.active => k.isActive,
        KarigarFilter.inactive => !k.isActive,
        KarigarFilter.all => true,
      };
      if (!statusOk) return false;
      if (q.isEmpty) return true;
      return k.name.toLowerCase().contains(q) ||
          k.phone.toLowerCase().contains(q) ||
          k.area.toLowerCase().contains(q);
    }).toList();
  }

  int get activeCount => _all.where((s) => s.karigar.isActive).length;

  /// Sum of what the owner still has to pay (only karigars with balance > 0).
  int get totalToPayPaise => _all
      .where((s) => s.balancePaise > 0)
      .fold(0, (sum, s) => sum + s.balancePaise);

  /// Sum of advances given (karigars with balance < 0), as a positive number.
  int get totalAdvancePaise => _all
      .where((s) => s.balancePaise < 0)
      .fold(0, (sum, s) => sum - s.balancePaise);

  void setFilter(KarigarFilter value) {
    if (value == _filter) return;
    _filter = value;
    notifyListeners();
  }

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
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
      notifyListeners();
    }
  }

  Future<int> save(Karigar karigar) async {
    final id = await _repository.save(karigar);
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

  /// Fresh numbers for one karigar (used by the detail screen).
  KarigarSummary? byId(int id) {
    for (final s in _all) {
      if (s.karigar.id == id) return s;
    }
    return null;
  }
}
