import 'package:flutter/foundation.dart';

import '../data/backup_service.dart';
import '../data/supabase_backup_service.dart';

/// State for Supabase online backup and restore.
class OnlineBackupStore extends ChangeNotifier {
  OnlineBackupStore(
    this._online,
    this._backup, {
    this.onRestored,
  });

  final SupabaseBackupService _online;
  final BackupService _backup;
  final Future<void> Function()? onRestored;

  SupabaseConfig _config = SupabaseConfig.empty;
  bool _signedIn = false;
  bool _busy = false;
  DateTime? _lastOnline;
  List<OnlineBackup> _copies = const [];
  SupabaseProblem? _problem;
  int _version = 0;

  SupabaseConfig get config => _config;
  bool get signedIn => _signedIn;
  bool get busy => _busy;
  DateTime? get lastOnline => _lastOnline;
  List<OnlineBackup> get copies => _copies;
  SupabaseProblem? get problem => _problem;
  int get version => _version;

  Future<void> load() async {
    _config = await _online.loadConfig();
    _signedIn = await _online.hasSession();
    _lastOnline = await _online.lastOnlineBackup();
    _problem = null;
    _version++;
    notifyListeners();
  }

  Future<void> saveConfig(SupabaseConfig config) async {
    await _online.saveConfig(config);
    _config = await _online.loadConfig();
    _version++;
    notifyListeners();
  }

  Future<bool> signIn(String password) => _run(() async {
    await _online.signIn(password);
    _signedIn = true;
    _copies = await _online.list();
    return true;
  });

  Future<bool> backUpNow({DateTime? day}) => _run(() async {
    final json = await _backup.export();
    await _online.upload(json, day: day);
    _lastOnline = await _online.lastOnlineBackup();
    _copies = await _online.list();
    return true;
  });

  Future<bool> refreshList() => _run(() async {
    _copies = await _online.list();
    return true;
  });

  /// Downloads [name] and checks its contents before the user confirms.
  /// Returns `null` when downloading fails.
  Future<(String, BackupSummary)?> prepareRestore(String name) async {
    if (_busy) return null;
    _busy = true;
    _problem = null;
    notifyListeners();
    try {
      final json = await _online.download(name);
      final summary = _backup.inspect(json);
      return (json, summary);
    } on SupabaseException catch (e) {
      _problem = e.problem;
      if (e.problem == SupabaseProblem.sessionExpired) {
        _signedIn = false;
      }
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> applyRestore(String json) => _run(() async {
    await _backup.restore(json);
    await onRestored?.call();
    return true;
  });

  Future<void> signOut() async {
    await _online.signOut();
    _signedIn = false;
    _copies = const [];
    _problem = null;
    _version++;
    notifyListeners();
  }

  Future<bool> _run(Future<bool> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _problem = null;
    notifyListeners();
    try {
      final ok = await action();
      _version++;
      return ok;
    } on SupabaseException catch (e) {
      _problem = e.problem;
      if (e.problem == SupabaseProblem.sessionExpired) {
        _signedIn = false;
      }
      return false;
    } catch (_) {
      _problem = SupabaseProblem.unknown;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
