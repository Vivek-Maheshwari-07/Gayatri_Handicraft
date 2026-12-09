import 'package:flutter/foundation.dart';

import '../data/lot.dart';
import '../data/lot_repository.dart';
import '../data/receipt.dart';
import '../data/receipt_repository.dart';

/// Keeps the lot lists of the karigars the owner has opened, and reloads them
/// after every change (lots and the receipts inside them). [onChanged] lets
/// other stores (karigar balances, lot counts) refresh too.
class LotStore extends ChangeNotifier {
  LotStore(this._repository, this._receipts, {this.onChanged});

  final LotRepository _repository;
  final ReceiptRepository _receipts;
  final Future<void> Function()? onChanged;

  final Map<int, List<LotSummary>> _byKarigar = {};
  int _version = 0;

  /// Goes up with every change so open screens know to reload.
  int get version => _version;

  List<LotSummary> lotsFor(int karigarId) =>
      _byKarigar[karigarId] ?? const [];

  bool hasLoaded(int karigarId) => _byKarigar.containsKey(karigarId);

  Future<void> load(int karigarId) async {
    _byKarigar[karigarId] = await _repository.forKarigar(karigarId);
    notifyListeners();
  }

  Future<String> nextBillNo(int karigarId) => _repository.nextBillNo(karigarId);

  Future<bool> billNoExists(int karigarId, String billNo, {int? excludeLotId}) =>
      _repository.billNoExists(karigarId, billNo, excludeLotId: excludeLotId);

  Future<Lot?> getLot(int lotId) => _repository.get(lotId);

  Future<List<String>> itemNames() => _repository.itemNames();

  Future<int?> lastRatePaise(String name) => _repository.lastRatePaise(name);

  Future<int> create(Lot lot) async {
    final id = await _repository.create(lot);
    await _changed(lot.karigarId);
    return id;
  }

  Future<void> update(Lot lot) async {
    await _repository.update(lot);
    await _changed(lot.karigarId);
  }

  Future<void> delete(Lot lot) async {
    await _repository.delete(lot.id!);
    await _changed(lot.karigarId);
  }

  Future<List<Receipt>> receiptsFor(int lotId) => _receipts.forLot(lotId);

  /// Adds a receipt, or changes it when it has an id. Throws
  /// [ReceiptException] when the numbers do not add up.
  Future<void> saveReceipt(Receipt receipt, {required int karigarId}) async {
    await _receipts.save(receipt);
    await _changed(karigarId);
  }

  Future<void> deleteReceipt(int receiptId, {required int karigarId}) async {
    await _receipts.delete(receiptId);
    await _changed(karigarId);
  }

  Future<void> _changed(int karigarId) async {
    _version++;
    await load(karigarId);
    await onChanged?.call();
  }
}
