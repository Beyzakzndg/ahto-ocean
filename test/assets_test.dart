import 'dart:io';

import 'package:ahto_ocean/widgets/ocean_backdrop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('oyunda kullanılan görseller projede ve pubspec içinde bulunur', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final asset in [
      'assets/characters/ahto.png',
      OceanBackdrop.reefImage,
    ]) {
      expect(File(asset).existsSync(), isTrue, reason: '$asset eksik');
      expect(pubspec, contains('- $asset'), reason: '$asset pubspec dışında');
    }
  });
}
