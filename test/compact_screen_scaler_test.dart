import 'package:ahto_ocean/widgets/compact_screen_scaler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('tablet boyutları değişmez', () {
    expect(
      CompactScreenScaler.virtualSize(const Size(1280, 800)),
      const Size(1280, 800),
    );
  });

  test('kısa telefon ekranı orantılı büyütülmüş sanal alana çizilir', () {
    final v = CompactScreenScaler.virtualSize(const Size(869, 411));
    expect(v.height, 640);
    expect(v.width / v.height, closeTo(869 / 411, 1e-9));
  });
}
