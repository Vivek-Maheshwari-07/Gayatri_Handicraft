import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import '../data/backup_files.dart';
import '../data/backup_service.dart';

/// Backup and restore for the screens. [onRestored] reloads the other stores
/// once the data has been replaced.
class BackupStore extends ChangeNotifier {
  BackupStore(this._service, this._files, {this.onRestored});

  final BackupService _service;
  final BackupFiles _files;
  final Future<void> Function()? onRestored;

  DateTime? _lastBackup;
  int _version = 0;

  DateTime? get lastBackup => _lastBackup;

  /// Goes up whenever the backup day or the data changes.
  int get version => _version;

  Future<void> load() async {
    _lastBackup = await _service.lastBackup();
    _version++;
    notifyListeners();
  }

  /// Makes the file and opens the share sheet. True when it was sent on.
  Future<bool> backupAndShare({DateTime? today}) async {
    final day = today ?? Dates.today();
    final text = await _service.export();
    final done = await _files.share(BackupService.fileName(day), text);
    if (done) await _remember(day);
    return done;
  }

  /// Makes the file and lets the user save it. True when it was saved.
  Future<bool> backupToPhone({DateTime? today}) async {
    final day = today ?? Dates.today();
    final text = await _service.export();
    final done = await _files.save(BackupService.fileName(day), text);
    if (done) await _remember(day);
    return done;
  }

  Future<void> _remember(DateTime day) async {
    await _service.markBackedUp(day);
    await load();
  }

  /// The text of a file the user chose, or null when cancelled.
  /// Throws [BackupException] when the file cannot be read as text.
  Future<String?> pickBackup() async {
    try {
      return await _files.pickText();
    } on FormatException {
      throw const BackupException(BackupProblem.unreadable);
    }
  }

  BackupSummary inspect(String text) => _service.inspect(text);

  Future<void> restore(String text) async {
    await _service.restore(text);
    await onRestored?.call();
    await load();
  }
}
