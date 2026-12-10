import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:purse_manager/core/dates.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/backup_service.dart';
import 'package:purse_manager/data/settings_repository.dart';
import 'package:purse_manager/state/locale_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    await initializeDateFormatting();
  });

  tearDown(() {
    Dates.locale = 'en';
  });

  group('LocaleStore', () {
    late Database db;
    late SettingsRepository settings;

    setUp(() async {
      db = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      settings = SettingsRepository(db);
    });

    tearDown(() async => db.close());

    test('defaults to en, persists setLanguage, restores on load, ignores unknown', () async {
      final store = LocaleStore(settings);
      expect(store.locale.languageCode, 'en');

      await store.load();
      expect(store.locale.languageCode, 'en');
      expect(Dates.locale, 'en');

      await store.setLanguage('gu');
      expect(store.locale.languageCode, 'gu');
      expect(Dates.locale, 'gu');
      expect(await settings.get('language'), 'gu');

      // Unknown code is ignored.
      await store.setLanguage('fr');
      expect(store.locale.languageCode, 'gu');
      expect(await settings.get('language'), 'gu');

      // New store instance restores persisted language on load.
      final restored = LocaleStore(settings);
      await restored.load();
      expect(restored.locale.languageCode, 'gu');
      expect(Dates.locale, 'gu');
    });
  });

  group('Dates.display', () {
    test('formats differently in gu vs en while keeping toDb/fromDb unchanged', () {
      final date = DateTime(2026, 12, 9);
      Dates.locale = 'en';
      final enText = Dates.display(date);
      expect(enText, '09 Dec 2026');
      expect(Dates.toDb(date), '2026-12-09');

      Dates.locale = 'gu';
      final guText = Dates.display(date);
      expect(guText, isNot(enText));
      expect(guText, contains('2026'));
      expect(Dates.toDb(date), '2026-12-09');
      expect(Dates.fromDb('2026-12-09'), date);
    });
  });

  group('BackupService language exclusion', () {
    late Database db;
    late BackupService backup;
    late SettingsRepository settings;

    setUp(() async {
      db = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      backup = BackupService(db);
      settings = SettingsRepository(db);
    });

    tearDown(() async => db.close());

    test('export excludes language; restore keeps current language and ignores file language', () async {
      await settings.set('language', 'gu');
      await settings.set('shop_address', 'Main Road');

      final jsonText = await backup.export(now: DateTime(2026, 12, 9));
      final decoded = jsonDecode(jsonText) as Map<String, Object?>;
      final data = decoded['data']! as Map<String, Object?>;
      final settingRows = (data['settings']! as List<Object?>).cast<Map<String, Object?>>();

      expect(settingRows.any((r) => r['key'] == 'language'), isFalse);
      expect(settingRows.any((r) => r['key'] == 'last_backup'), isFalse);
      expect(settingRows.any((r) => r['key'] == 'shop_address'), isTrue);

      // Inject a language row into the backup JSON and restore on a phone set to 'gu'.
      settingRows.add({'key': 'language', 'value': 'en'});
      final tampered = jsonEncode(decoded);

      await backup.restore(tampered);
      expect(await settings.get('language'), 'gu');
      expect(await settings.get('shop_address'), 'Main Road');
    });
  });

  group('ARB completeness', () {
    test('app_en.arb and app_gu.arb have matching keys, placeholders, and plurals', () {
      final enMap = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
      final guMap = jsonDecode(File('lib/l10n/app_gu.arb').readAsStringSync()) as Map<String, dynamic>;

      final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();
      final guKeys = guMap.keys.where((k) => !k.startsWith('@')).toSet();

      expect(guMap['@@locale'], 'gu');
      expect(guKeys.difference(enKeys), isEmpty, reason: 'Extra keys in app_gu.arb');
      expect(enKeys.difference(guKeys), isEmpty, reason: 'Missing keys in app_gu.arb');

      final placeholderRe = RegExp(r'\{(\w+)\}');
      for (final key in enKeys) {
        final enVal = enMap[key] as String;
        final guVal = guMap[key] as String;
        expect(guVal.trim(), isNotEmpty, reason: 'Empty translation for $key');

        if (enVal.contains('plural,')) {
          expect(guVal, contains('plural,'), reason: 'Missing ICU plural in $key');
          for (final branch in ['=0{', '=1{', 'other{']) {
            if (enVal.contains(branch)) {
              expect(guVal, contains(branch), reason: 'Missing $branch in $key');
            }
          }
        } else {
          final enPlaceholders = placeholderRe.allMatches(enVal).map((m) => m.group(1)!).toSet();
          final guPlaceholders = placeholderRe.allMatches(guVal).map((m) => m.group(1)!).toSet();
          expect(
            guPlaceholders,
            containsAll(enPlaceholders),
            reason: 'Placeholder mismatch for $key: expected $enPlaceholders, got $guPlaceholders',
          );
        }
      }
    });
  });
}
