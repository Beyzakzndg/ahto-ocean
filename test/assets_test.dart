import 'dart:io';

import 'package:ahto_ocean/models/sea_friend.dart';
import 'package:ahto_ocean/widgets/ocean_backdrop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('oyunda kullanılan görseller projede ve pubspec içinde bulunur', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/characters/'));
    expect(pubspec, contains('- ${OceanBackdrop.reefImage}'));
    final files = [
      'assets/characters/ahto.png',
      OceanBackdrop.reefImage,
      for (final f in SeaFriend.values)
        if (f.assetBase != null)
          for (final suffix in ['', '_blink', '_tail'])
            '${f.assetBase}$suffix.png',
    ];
    for (final asset in files) {
      expect(File(asset).existsSync(), isTrue, reason: '$asset eksik');
    }
  });
}
