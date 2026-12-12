import 'package:material_ui/material_ui.dart';

/// Oyunun dört ana karakteri.
enum SeaFriend {
  ahto('Ahto', 'Meraklı ahtapot', Color(0xFFFF8A3D), null, Offset.zero),
  whale(
    'Balina',
    'Sevimli mavi balina',
    Color(0xFF4C9BF0),
    'assets/characters/whale',
    Offset(.21, .465),
  ),
  orca(
    'Orka',
    'Neşeli katil balina',
    Color(0xFF2A3048),
    'assets/characters/orca',
    Offset(.215, .455),
  ),
  dolphin(
    'Yunus',
    'Hızlı ve oyuncu yunus',
    Color(0xFF6F86F4),
    'assets/characters/dolphin',
    Offset(.22, .47),
  );

  const SeaFriend(
    this.title,
    this.subtitle,
    this.color,
    this.assetBase,
    this.tailPivot,
  );

  final String title;
  final String subtitle;
  final Color color;

  /// Sprite dosyalarının ortak yolu (`<base>.png`, `_blink.png`, `_tail.png`).
  /// Ahto için boş: Ahto kendi çizimini ve kıyafetlerini kullanır.
  final String? assetBase;

  /// Kuyruğun gövdeye bağlandığı nokta (0..1, sprite tuvali içinde).
  final Offset tailPivot;

  static SeaFriend? byName(String? name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }

  /// Evde misafir olabilen arkadaşlar.
  static const guests = [whale, orca, dolphin];
}
