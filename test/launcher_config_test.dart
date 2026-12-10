import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidManifest uses @string/app_name and keeps allowBackup=false and INTERNET', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, isNot(contains('purse_manager')));
    expect(manifest, contains('android:label="@string/app_name"'));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('strings.xml and values-gu/strings.xml set app_name to Gayatri Handicraft', () {
    for (final path in [
      'android/app/src/main/res/values/strings.xml',
      'android/app/src/main/res/values-gu/strings.xml',
    ]) {
      final xml = File(path).readAsStringSync();
      expect(xml, contains('<string name="app_name">Gayatri Handicraft</string>'), reason: path);
    }
  });

  test('adaptive icon, monochrome, and 512px store icon files exist', () {
    for (final path in [
      'android/app/src/main/res/values/colors.xml',
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml',
      'assets/icon/app_icon_512.png',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    final icXml = File('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml').readAsStringSync();
    expect(icXml, contains('@color/ic_launcher_background'));
    expect(icXml, contains('@mipmap/ic_launcher_foreground'));
    expect(icXml, contains('@mipmap/ic_launcher_monochrome'));
  });
}
