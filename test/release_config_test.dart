import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release build uses key.properties and release signingConfig', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    expect(gradle, contains('key.properties'));
    expect(gradle, contains('signingConfigs'));
    expect(gradle, contains('create("release")'));

    final releaseBlockMatch = RegExp(
      r'release\s*\{[^}]*\}',
      dotAll: true,
    ).firstMatch(gradle);
    expect(releaseBlockMatch, isNotNull);
    final releaseBlock = releaseBlockMatch!.group(0)!;
    expect(releaseBlock, isNot(contains('getByName("debug")')));
  });
}
