import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();
  final mainManifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  final releaseManifest = File(
    'android/app/src/release/AndroidManifest.xml',
  ).readAsStringSync();

  test('Google Play paket adı ve hedef API sabit kalır', () {
    expect(
      gradle,
      contains('applicationId = "io.github.beyzakzndg.ahtoocean"'),
    );
    expect(gradle, isNot(contains('com.example')));
    expect(gradle, contains('targetSdk = 36'));
  });

  test('release imzası depoya yazılmaz, ortamdan okunur', () {
    expect(gradle, contains('AHTO_REQUIRE_RELEASE_SIGNING'));
    expect(File('android/key.properties.example').existsSync(), isTrue);
    expect(gradle, isNot(contains('storePassword = "')));
  });

  test('çocuk uygulaması: izin yok, yedekleme kapalı', () {
    expect(mainManifest, isNot(contains('<uses-permission')));
    expect(mainManifest, contains('android:allowBackup="false"'));
    for (final permission in [
      'android.permission.INTERNET',
      'com.google.android.gms.permission.AD_ID',
      'android.permission.ACCESS_FINE_LOCATION',
      'android.permission.RECORD_AUDIO',
      'android.permission.CAMERA',
    ]) {
      expect(
        releaseManifest,
        contains('$permission" tools:node="remove"'),
        reason: permission,
      );
    }
  });
}
