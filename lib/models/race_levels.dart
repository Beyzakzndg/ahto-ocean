import 'package:material_ui/material_ui.dart';

/// Büyük Okyanus Yarışı 2.0: 5 dünya × 10 seviye.
enum RaceWorld {
  coral(
    'Mercan Krallığı',
    [Color(0xFF8BE3F7), Color(0xFF34A9DE), Color(0xFF0F6CA8)],
    [Color(0xFFF8E3A8), Color(0xFFE3BF73)],
    Color(0xFFFF7A9C),
    Icons.spa_rounded,
  ),
  ice(
    'Buz Krallığı',
    [Color(0xFFE6F7FF), Color(0xFF9ED8F2), Color(0xFF4C9CCB)],
    [Color(0xFFFFFFFF), Color(0xFFD5E9F5)],
    Color(0xFF7FD3FF),
    Icons.ac_unit_rounded,
  ),
  wreck(
    'Batık Gemiler',
    [Color(0xFF6CC6C0), Color(0xFF2E8A8C), Color(0xFF13505E)],
    [Color(0xFFD9C08A), Color(0xFFB0905A)],
    Color(0xFFC98A4B),
    Icons.sailing_rounded,
  ),
  glow(
    'Işıltılı Okyanus',
    [Color(0xFF3A3F9E), Color(0xFF1E2470), Color(0xFF0B0F3D)],
    [Color(0xFF41407E), Color(0xFF26245A)],
    Color(0xFF6CFFE4),
    Icons.auto_awesome_rounded,
  ),
  rainbow(
    'Gökkuşağı Krallığı',
    [Color(0xFFFFD6F2), Color(0xFFB7C8FF), Color(0xFF7DB6F7)],
    [Color(0xFFFFF0C2), Color(0xFFFFD08A)],
    Color(0xFFFF8FD8),
    Icons.looks_rounded,
  );

  const RaceWorld(this.title, this.water, this.sand, this.accent, this.icon);

  final String title;
  final List<Color> water;
  final List<Color> sand;
  final Color accent;
  final IconData icon;

  /// `assets/audio/` altındaki müzik dosyası.
  String get musicFile => 'music/race_$name.ogg';
}

/// Parkurda toplanan şeyler.
enum RacePickup { boost, rainbowStar, pearl, coin }

/// Bir parkur seviyesinin kalıcı tanımı (rastgelelik seviye numarasından
/// türetilir; aynı seviye her oynanışta aynıdır).
class RaceLevel {
  const RaceLevel(this.number);

  final int number;

  RaceWorld get world => RaceWorld.values[(number - 1) ~/ 10];

  /// Dünya içindeki sıra (1–10).
  int get stage => (number - 1) % 10 + 1;

  /// Gerçekçi oynayışta (çoğunlukla basılı) ~70 sn (seviye 1) ile
  /// ~120 sn (seviye 50) arası.
  double get trackLength => 15000 + (number - 1) * 220.0;

  int get seed => number * 7919;

  /// Yumuşak engeller (çarpınca nazikçe kenara kayar, yavaşlatmaz).
  bool get hasBumpers => number > 10;

  /// Akıntı bölgeleri (içinde hızlanır).
  bool get hasCurrents => number > 20;

  /// Halkalar: içinden geçince hız.
  bool get hasRings => number > 3;

  /// Her 5 seviyede bir özel hediye.
  RaceGift? get gift => RaceLevels.gifts[number];
}

enum RaceGiftKind { coins, item }

class RaceGift {
  const RaceGift.coins(this.coins) : kind = RaceGiftKind.coins, itemId = null;
  const RaceGift.item(this.itemId) : kind = RaceGiftKind.item, coins = 0;

  final RaceGiftKind kind;
  final int coins;

  /// Market kataloğundaki eşya; evde veya giyinme odasında kullanılır.
  final String? itemId;
}

abstract final class RaceLevels {
  static const count = 50;

  static const gifts = <int, RaceGift>{
    5: RaceGift.coins(300),
    10: RaceGift.item('crown'),
    15: RaceGift.coins(400),
    20: RaceGift.item('scarf'),
    25: RaceGift.item('treasure_chest'),
    30: RaceGift.item('pirate_hat'),
    35: RaceGift.item('star_garland'),
    40: RaceGift.item('heart_glasses'),
    45: RaceGift.coins(500),
    50: RaceGift.item('trophy'),
  };

  static RaceLevel level(int n) => RaceLevel(n.clamp(1, count));

  /// Yıldız: bitiren herkes en az 1 alır (kaybetmek yok).
  static int starsFor(int collected, int total) {
    if (total <= 0) return 3;
    final f = collected / total;
    return 1 + (f >= .4 ? 1 : 0) + (f >= .75 ? 1 : 0);
  }
}
