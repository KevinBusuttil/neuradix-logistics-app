import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android toolchain supports current native plugins', () {
    final settings = File('android/settings.gradle.kts').readAsStringSync();
    final appBuild = File('android/app/build.gradle.kts').readAsStringSync();

    expect(
      settings,
      contains('id("org.jetbrains.kotlin.android") version "2.2.0"'),
    );
    expect(appBuild, contains('ndkVersion = "27.0.12077973"'));
  });
}
