import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import 'app_database.dart';

/// A backup file that cannot be read or does not belong to this app.
class BackupException implements Exception {
  const BackupException(this.reason);

  final BackupProblem reason;

  @override
  String toString() => 'BackupException($reason)';
}

enum BackupProblem {
  /// Not JSON, or not shaped like a backup.
  unreadable,

  /// Valid JSON but made by something else.
  notOurs,

  /// Made by a newer version of the app.
  tooNew,
}

/// What a backup file holds, shown before it replaces the real data.
class BackupSummary {
  const BackupSummary({
    required this.createdAt,
    required this.karigars,
    required this.helpers,
    required this.lots,
    required this.payments,
  });

  final DateTime? createdAt;
  final int karigars;
  final int helpers;
  final int lots;
  final int payments;
}

/// Writes the whole database to one JSON text and puts it back.
///
/// JSON (and not a copy of the SQLite file) so a restore runs inside the open
/// database, in one transaction: a bad file leaves the data untouched.
class BackupService {
  BackupService(this._db);

  final Database _db;

  static const String marker = 'gayatri-handicraft-backup';
  static const int formatVersion = 1;
  static const String lastBackupKey = 'last_backup';
  static const String languageKey = 'language';
  static const String supabaseUrlKey = 'supabase_url';
  static const String supabaseAnonKeyKey = 'supabase_anon_key';
  static const String supabaseEmailKey = 'supabase_email';
  static const String supabaseRefreshTokenKey = 'supabase_refresh_token';
  static const String lastOnlineBackupKey = 'last_online_backup';
  static const Set<String> excludedSettingsKeys = {
    lastBackupKey,
    languageKey,
    supabaseUrlKey,
    supabaseAnonKeyKey,
    supabaseEmailKey,
    supabaseRefreshTokenKey,
    lastOnlineBackupKey,
  };

  /// Parents before children, so rows can be inserted in this order and
  /// deleted in the reverse order with foreign keys on.
  static const List<String> tables = [
    'settings',
    'karigars',
    'helpers',
    'lots',
    'lot_items',
    'receipts',
    'receipt_lines',
    'payments',
    'adjustments',
    'helper_hours',
    'helper_payments',
  ];

  static final RegExp _columnName = RegExp(r'^[a-z][a-z0-9_]*$');

  /// "Gayatri-Handicraft-backup-2026-12-09.json"
  static String fileName(DateTime day) =>
      'Gayatri-Handicraft-backup-${Dates.toDb(day)}.json';

  /// The whole database as text.
  Future<String> export({DateTime? now}) async {
    final stamp = now ?? DateTime.now();
    final data = <String, Object?>{};
    final excludedPlaceholders = List.filled(excludedSettingsKeys.length, '?').join(',');
    final excludedArgs = excludedSettingsKeys.toList();
    for (final table in tables) {
      data[table] = table == 'settings'
          ? await _db.query(
              table,
              where: 'key NOT IN ($excludedPlaceholders)',
              whereArgs: excludedArgs,
              orderBy: 'key',
            )
          : await _db.query(table, orderBy: 'id');
    }
    return const JsonEncoder.withIndent(' ').convert({
      'app': marker,
      'format': formatVersion,
      'schema': AppDatabase.version,
      'created': stamp.toIso8601String(),
      'data': data,
    });
  }

  /// Checks [json] and says what is inside. Throws [BackupException].
  BackupSummary inspect(String json) {
    final parsed = _parse(json);
    return BackupSummary(
      createdAt: parsed.createdAt,
      karigars: parsed.tables['karigars']!.length,
      helpers: parsed.tables['helpers']!.length,
      lots: parsed.tables['lots']!.length,
      payments: parsed.tables['payments']!.length,
    );
  }

  /// Replaces everything with the content of [json]. All or nothing.
  Future<void> restore(String json) async {
    final parsed = _parse(json);
    final excludedPlaceholders = List.filled(excludedSettingsKeys.length, '?').join(',');
    final excludedArgs = excludedSettingsKeys.toList();
    await _db.transaction((txn) async {
      for (final table in tables.reversed) {
        if (table == 'settings') {
          await txn.delete(
            table,
            where: 'key NOT IN ($excludedPlaceholders)',
            whereArgs: excludedArgs,
          );
        } else {
          await txn.delete(table);
        }
      }
      for (final table in tables) {
        for (final row in parsed.tables[table]!) {
          if (table == 'settings' && excludedSettingsKeys.contains(row['key'])) {
            continue;
          }
          await txn.insert(table, row);
        }
      }
    });
  }

  Future<DateTime?> lastBackup() async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [lastBackupKey]);
    if (rows.isEmpty) return null;
    return Dates.fromDb(rows.first['value'] as String);
  }

  /// Remember that a backup was made on [day].
  Future<void> markBackedUp(DateTime day) => _db.insert(
    'settings',
    {'key': lastBackupKey, 'value': Dates.toDb(day)},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  _Parsed _parse(String json) {
    final Object? root;
    try {
      root = jsonDecode(json);
    } catch (_) {
      throw const BackupException(BackupProblem.unreadable);
    }
    if (root is! Map<String, Object?>) {
      throw const BackupException(BackupProblem.unreadable);
    }
    if (root['app'] != marker) {
      throw const BackupException(BackupProblem.notOurs);
    }
    final format = root['format'];
    final schema = root['schema'];
    if (format is! int || schema is! int) {
      throw const BackupException(BackupProblem.unreadable);
    }
    if (format > formatVersion || schema > AppDatabase.version) {
      throw const BackupException(BackupProblem.tooNew);
    }
    final data = root['data'];
    if (data is! Map<String, Object?>) {
      throw const BackupException(BackupProblem.unreadable);
    }

    final result = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      final list = data[table];
      if (list is! List<Object?>) {
        throw const BackupException(BackupProblem.unreadable);
      }
      final rows = <Map<String, Object?>>[];
      for (final item in list) {
        if (item is! Map<String, Object?>) {
          throw const BackupException(BackupProblem.unreadable);
        }
        for (final entry in item.entries) {
          final v = entry.value;
          if (!_columnName.hasMatch(entry.key) || !(v == null || v is num || v is String)) {
            throw const BackupException(BackupProblem.unreadable);
          }
        }
        rows.add(item);
      }
      result[table] = rows;
    }

    DateTime? created;
    final c = root['created'];
    if (c is String) created = DateTime.tryParse(c);
    return _Parsed(result, created);
  }
}

class _Parsed {
  const _Parsed(this.tables, this.createdAt);

  final Map<String, List<Map<String, Object?>>> tables;
  final DateTime? createdAt;
}
