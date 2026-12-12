// Oyun nesnelerinin (SeaItem) düz PNG'lerini çizer; ardından
//   python tool/inflate_items.py --props
// bunları assets/props/<ad>.png olarak 3D ışıklandırır.
//   flutter test --no-test-assets tool/bake_sea_items_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ahto_ocean/widgets/sea_art.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('oyun nesnelerini düz PNG olarak çiz', () async {
    final out = Directory('build/sea_flat')..createSync(recursive: true);
    for (final item in SeaItem.values) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      SeaItemPainter(
        item,
        shadow: false,
      ).paint(canvas, const ui.Size(512, 512));
      final image = await recorder.endRecording().toImage(512, 512);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${out.path}/${item.name}.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
    }
  });
}
