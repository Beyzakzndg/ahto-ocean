import 'package:material_ui/material_ui.dart';

import '../widgets/sea_art.dart';
import 'ocean_region.dart';

/// Beş oyun dünyası; her birinde on oyun bulunur.
enum GameWorld {
  coralKingdom(
    'Mercan Krallığı',
    'Renkli mercanlar arasında oyunlar',
    Color(0xFFFF7B8A),
    SeaItem.coralBush,
  ),
  careCenter(
    'Okyanus Bakım Merkezi',
    'Deniz dostlarına şefkatle bak',
    Color(0xFF5CC4EC),
    SeaItem.toothbrush,
  ),
  treasureIsland(
    'Hazine Adası',
    'Gizli hazineleri keşfet',
    Color(0xFFB58BE8),
    SeaItem.goldenKey,
  ),
  funPark(
    'Eğlence Parkı',
    'Yarış, müzik ve dans',
    Color(0xFF4FCB9A),
    SeaItem.toyDolphin,
  ),
  ahtoTown(
    'Ahto Kasabası',
    'Pişir, süsle ve inşa et',
    Color(0xFFFFB347),
    SeaItem.shellLamp,
  );

  const GameWorld(this.title, this.subtitle, this.color, this.emblem);

  final String title;
  final String subtitle;
  final Color color;
  final SeaItem emblem;
}

/// Katalogdaki tek bir oyun.
///
/// [kind] boşsa oyun henüz yapılmadı: listede "Yakında" olarak dürüstçe
/// gösterilir, kilidi açılamaz ve sahte bir ekran açılmaz.
class GameInfo {
  const GameInfo({
    required this.id,
    required this.world,
    required this.title,
    required this.price,
    this.kind,
    this.art,
  });

  final String id;
  final GameWorld world;
  final String title;

  /// Kilit açma bedeli (oyun altını). İlk oyun için 0.
  final int price;
  final MiniGameKind? kind;

  /// Kartta gösterilecek çizim; boşsa dünyanın amblemi kullanılır.
  final SeaItem? art;

  bool get playable => kind != null;

  /// Mevcut mini oyun sayfaları [OceanRegion] bekler.
  OceanRegion? get region =>
      kind == null ? null : oceanRegions.firstWhere((r) => r.kind == kind);
}

abstract final class GameCatalog {
  static const firstFreeGameId = 'coral_bubble_battle';

  /// Bir dünyadaki oyunların fiyatı; ilerideki dünyalar biraz daha pahalı
  /// ama tek bir oyunu tekrar tekrar oynamayı gerektirmeyecek kadar uygun.
  static const _worldPrice = {
    GameWorld.coralKingdom: 150,
    GameWorld.careCenter: 180,
    GameWorld.treasureIsland: 200,
    GameWorld.funPark: 200,
    GameWorld.ahtoTown: 220,
  };

  static int priceFor(GameWorld world) => _worldPrice[world]!;

  static final List<GameInfo> games = [
    ..._world(GameWorld.coralKingdom, [
      (
        'coral_bubble_battle',
        'Baloncuk Savaşı',
        MiniGameKind.bubbleBattle,
        SeaItem.pearl,
      ),
      (
        'coral_crab_catch',
        'Yengeç Yakalama',
        MiniGameKind.crabCatch,
        SeaItem.berry,
      ),
      (
        'coral_fish_rescue',
        'Balık Kurtarma',
        MiniGameKind.fishRescue,
        SeaItem.seaweed,
      ),
      (
        'coral_pearl_collect',
        'İnci Toplama',
        MiniGameKind.pearlCollect,
        SeaItem.pearl,
      ),
      (
        'coral_star_match',
        'Deniz Yıldızı Eşleştirme',
        MiniGameKind.starMatch,
        SeaItem.seashell,
      ),
      (
        'coral_painting',
        'Mercan Boyama',
        MiniGameKind.coralPainting,
        SeaItem.coralJewel,
      ),
      (
        'coral_fish_feeding',
        'Balık Besleme',
        MiniGameKind.fishFeeding,
        SeaItem.seaweedLeaf,
      ),
      (
        'coral_jelly_dance',
        'Denizanası Dansı',
        MiniGameKind.jellyDance,
        SeaItem.seaPlant,
      ),
      (
        'coral_shell_puzzle',
        'Kabuk Bulmaca',
        MiniGameKind.shellPuzzle,
        SeaItem.seashell,
      ),
      (
        'coral_garden',
        'Mercan Bahçesi',
        MiniGameKind.coralGarden,
        SeaItem.coralBush,
      ),
    ]),
    ..._world(GameWorld.careCenter, [
      (
        'care_whale_teeth',
        'Balina Diş Fırçalama',
        MiniGameKind.whaleBrushing,
        SeaItem.toothbrush,
      ),
      (
        'care_turtle_bath',
        'Kaplumbağa Banyosu',
        MiniGameKind.turtleCleaning,
        SeaItem.sponge,
      ),
      (
        'care_dolphin_doctor',
        'Yunus Doktoru',
        MiniGameKind.dolphinDoctor,
        SeaItem.toyDolphin,
      ),
      (
        'care_shark_teeth',
        'Köpek Balığı Diş Bakımı',
        MiniGameKind.sharkTeeth,
        SeaItem.toothbrush,
      ),
      ('care_crab_clean', 'Yengeç Temizleme', null, null),
      ('care_fish_hospital', 'Balık Hastanesi', null, null),
      ('care_ahto_bath', "Ahto'nun Banyosu", null, null),
      ('care_hair_salon', 'Deniz Canlıları Kuaförü', null, null),
      ('care_hurt_star', 'Yaralı Deniz Yıldızı', null, null),
      (
        'care_penguin',
        'Penguen Bakımı',
        MiniGameKind.penguinCare,
        SeaItem.waterShell,
      ),
    ]),
    ..._world(GameWorld.treasureIsland, [
      (
        'treasure_shipwreck',
        'Batık Gemi Keşfi',
        MiniGameKind.treasureHunt,
        SeaItem.goldCoins,
      ),
      ('treasure_sand_dig', 'Kum Kazma', null, null),
      ('treasure_hidden_key', 'Gizli Anahtar', null, null),
      ('treasure_chest', 'Hazine Sandığı', null, null),
      ('treasure_submarine', 'Denizaltı Sürme', null, null),
      ('treasure_pearl_cave', 'İnci Mağarası', null, null),
      ('treasure_lost_map', 'Kayıp Harita', null, null),
      ('treasure_stone_secret', 'Taşların Altındaki Sır', null, null),
      ('treasure_pirate_repair', 'Korsan Gemisi Tamiri', null, null),
      ('treasure_temple', 'Antik Okyanus Tapınağı', null, null),
    ]),
    ..._world(GameWorld.funPark, [
      (
        'park_dolphin_race',
        'Yunus Yarışı',
        MiniGameKind.dolphinRace,
        SeaItem.toyDolphin,
      ),
      ('park_bubble_basket', 'Baloncuk Basketbolu', null, null),
      (
        'park_sub_train',
        'Denizaltı Treni',
        MiniGameKind.subTrain,
        SeaItem.captainHat,
      ),
      ('park_bowling', 'Su Altı Bowlingi', null, null),
      ('park_fish_maze', 'Balık Labirenti', null, null),
      ('park_balloons', 'Balon Uçurma', null, null),
      ('park_slide', 'Deniz Kaydırağı', null, null),
      ('park_orchestra', 'Okyanus Orkestrası', null, null),
      ('park_piano', 'Renkli Piyano', null, null),
      ('park_dance', 'Ahto ile Dans', null, null),
    ]),
    ..._world(GameWorld.ahtoTown, [
      ('town_pizza', 'Pizza Yapma', MiniGameKind.oceanKitchen, SeaItem.cheese),
      ('town_cake', 'Pasta Süsleme', MiniGameKind.cake, SeaItem.berry),
      (
        'town_ice_cream',
        'Dondurma Hazırlama',
        MiniGameKind.iceCream,
        SeaItem.pearl,
      ),
      ('town_juice', 'Meyve Suyu Yapma', null, null),
      ('town_market', 'Market Alışverişi', null, null),
      (
        'town_car_wash',
        'Araba Yıkama',
        MiniGameKind.carWash,
        SeaItem.soap,
      ),
      ('town_garden_water', 'Bahçe Sulama', null, null),
      ('town_toy_repair', 'Oyuncak Tamiri', null, null),
      ('town_aquarium', 'Akvaryum Tasarlama', null, null),
      ('town_build_house', 'Ev İnşa Etme', null, null),
    ]),
  ];

  static List<GameInfo> _world(
    GameWorld world,
    List<(String, String, MiniGameKind?, SeaItem?)> entries,
  ) => [
    for (final e in entries)
      GameInfo(
        id: e.$1,
        world: world,
        title: e.$2,
        price: e.$1 == firstFreeGameId ? 0 : priceFor(world),
        kind: e.$3,
        art: e.$4,
      ),
  ];

  static const bigRaceId = 'special_big_race';

  /// Dört karakterin birlikte yarıştığı özel oyun: dünyaların dışında,
  /// her zaman açık ve ücretsizdir.
  static const bigRace = GameInfo(
    id: bigRaceId,
    world: GameWorld.funPark,
    title: 'Büyük Okyanus Yarışı',
    price: 0,
    kind: MiniGameKind.bigRace,
    art: SeaItem.toyDolphin,
  );

  /// Dünyalardaki 50 oyun ve özel oyunlar.
  static final List<GameInfo> all = [...games, bigRace];

  static List<GameInfo> inWorld(GameWorld world) =>
      games.where((g) => g.world == world).toList();

  static GameInfo? byId(String id) {
    for (final g in all) {
      if (g.id == id) return g;
    }
    return null;
  }

  static GameInfo? forKind(MiniGameKind kind) {
    for (final g in all) {
      if (g.kind == kind) return g;
    }
    return null;
  }

  /// Önceki sürümün bölge numarası → yeni oyun kimliği.
  static const legacyRegionGame = {
    1: 'coral_bubble_battle',
    2: 'care_whale_teeth',
    3: 'care_turtle_bath',
    4: 'treasure_shipwreck',
    5: 'coral_fish_rescue',
    6: 'town_pizza',
    7: 'park_dolphin_race',
  };
}
