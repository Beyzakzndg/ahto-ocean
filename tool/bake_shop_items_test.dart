// Market eşyalarının kodla çizilmiş hâlini düz PNG olarak dışa aktarır.
// Ardından tool/inflate_items.py bu PNG'lere 3D ışıklandırma uygular.
//   flutter test --no-test-assets tool/bake_shop_items_test.dart
//   python tool/inflate_items.py
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ahto_ocean/models/shop_catalog.dart';
import 'package:ahto_ocean/widgets/shop_item_art.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('market eşyalarını düz PNG olarak çiz', () async {
    const px = 512.0;
    final out = Directory('build/item_flat')..createSync(recursive: true);
    for (final item in ShopCatalog.items) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      ShopItemPainter(item.id).paint(canvas, const ui.Size(px, px));
      final image = await recorder.endRecording().toImage(512, 512);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${out.path}/${item.id}.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
    }
  });
}
