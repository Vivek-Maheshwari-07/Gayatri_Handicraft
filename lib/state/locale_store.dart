import 'package:flutter/widgets.dart';

import '../core/dates.dart';
import '../data/settings_repository.dart';

/// App language setting (`en` or `gu`), persisted in `settings`.
class LocaleStore extends ChangeNotifier {
  LocaleStore(this._settings);

  static const String settingKey = 'language';
  static const List<String> supportedCodes = ['en', 'gu'];

  final SettingsRepository _settings;

  Locale _locale = const Locale('en');
  int _version = 0;

  Locale get locale => _locale;

  /// Goes up whenever the language is loaded or changed.
  int get version => _version;

  Future<void> load() async {
    final saved = await _settings.get(settingKey);
    final code = supportedCodes.contains(saved) ? saved! : 'en';
    _locale = Locale(code);
    Dates.locale = code;
    _version++;
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (!supportedCodes.contains(code)) return;
    await _settings.set(settingKey, code);
    _locale = Locale(code);
    Dates.locale = code;
    _version++;
    notifyListeners();
  }
}
