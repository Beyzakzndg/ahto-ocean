import 'package:material_ui/material_ui.dart';

/// Ahto'nun evindeki odalar.
enum HomeRoom {
  salon('Salon', Color(0xFFFFD9A8), Color(0xFFC9925A)),
  bedroom('Yatak Odası', Color(0xFFCDB8F5), Color(0xFF9C7BC8)),
  kitchen('Mutfak', Color(0xFFFFF0B8), Color(0xFFE0A86A)),
  bathroom('Banyo', Color(0xFFB9ECF5), Color(0xFF7CC3D6)),
  playroom('Oyun Odası', Color(0xFFFFC7D3), Color(0xFF7FC97F)),
  garden('Bahçe', Color(0xFF9EE3F0), Color(0xFFE8C77E)),
  dressing('Giyinme Odası', Color(0xFFFFD3E8), Color(0xFFB98CC9));

  const HomeRoom(this.title, this.wall, this.floor);

  final String title;
  final Color wall;
  final Color floor;

  static HomeRoom? byName(String name) {
    for (final r in values) {
      if (r.name == name) return r;
    }
    return null;
  }
}
