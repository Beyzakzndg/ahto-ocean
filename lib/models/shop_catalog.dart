import 'package:material_ui/material_ui.dart';

enum ShopCategory {
  furniture('Mobilyalar', Color(0xFFFF8A65)),
  electronics('Elektronik', Color(0xFF5C9DFF)),
  toys('Oyuncaklar', Color(0xFFFFC23D)),
  decor('Dekorasyon', Color(0xFFB98CF0)),
  clothes('Kıyafetler', Color(0xFFFF6F91)),
  garden('Bahçe', Color(0xFF5DC46E));

  const ShopCategory(this.title, this.color);

  final String title;
  final Color color;
}

/// Ahto'nun evde bir eşyayla yapabildiği şey. Hiçbiri ihtiyaç ya da ceza
/// değildir; yalnızca eğlenceli bir etkileşimdir.
enum HomeAction { none, sleep, eat, bath, play, watch, music }

/// Kıyafetin Ahto üzerinde durduğu yer.
enum ClothingSlot { head, eyes, neck }

class ShopItem {
  const ShopItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.action = HomeAction.none,
    this.slot,
    this.scale = 1,
  });

  /// Kalıcı kayıtta kullanılan benzersiz kimlik; asla değiştirilmemeli.
  final String id;
  final String name;
  final ShopCategory category;
  final int price;
  final HomeAction action;
  final ClothingSlot? slot;

  /// Odadaki görünür boyut çarpanı (büyük mobilyalar daha büyük).
  final double scale;

  bool get wearable => slot != null;
  bool get placeable => slot == null;
}

abstract final class ShopCatalog {
  static const _f = ShopCategory.furniture;
  static const _e = ShopCategory.electronics;
  static const _t = ShopCategory.toys;
  static const _d = ShopCategory.decor;
  static const _c = ShopCategory.clothes;
  static const _g = ShopCategory.garden;

  static const items = <ShopItem>[
    // Mobilyalar
    ShopItem(
      id: 'coral_chair',
      name: 'Mercan Koltuk',
      category: _f,
      price: 120,
      action: HomeAction.sleep,
    ),
    ShopItem(
      id: 'shell_sofa',
      name: 'İstiridye Kanepe',
      category: _f,
      price: 220,
      action: HomeAction.sleep,
      scale: 1.5,
    ),
    ShopItem(
      id: 'shell_bed',
      name: 'Deniz Kabuğu Yatak',
      category: _f,
      price: 260,
      action: HomeAction.sleep,
      scale: 1.6,
    ),
    ShopItem(
      id: 'dining_table',
      name: 'Yuvarlak Yemek Masası',
      category: _f,
      price: 180,
      action: HomeAction.eat,
      scale: 1.3,
    ),
    ShopItem(
      id: 'kitchen_stove',
      name: 'Mercan Ocak',
      category: _f,
      price: 200,
      action: HomeAction.eat,
      scale: 1.2,
    ),
    ShopItem(
      id: 'fridge',
      name: 'Buzdolabı',
      category: _f,
      price: 210,
      action: HomeAction.eat,
      scale: 1.4,
    ),
    ShopItem(
      id: 'bathtub',
      name: 'Köpüklü Küvet',
      category: _f,
      price: 240,
      action: HomeAction.bath,
      scale: 1.5,
    ),
    ShopItem(
      id: 'bookshelf',
      name: 'Kitaplık',
      category: _f,
      price: 160,
      scale: 1.4,
    ),
    ShopItem(
      id: 'wardrobe',
      name: 'Dolap',
      category: _f,
      price: 190,
      scale: 1.5,
    ),
    ShopItem(
      id: 'round_rug',
      name: 'Dalga Desenli Halı',
      category: _f,
      price: 90,
      scale: 1.4,
    ),
    ShopItem(
      id: 'beanbag',
      name: 'Armut Minder',
      category: _f,
      price: 110,
      action: HomeAction.sleep,
    ),
    // Elektronik
    ShopItem(
      id: 'tv',
      name: 'Televizyon',
      category: _e,
      price: 250,
      action: HomeAction.watch,
      scale: 1.3,
    ),
    ShopItem(
      id: 'radio',
      name: 'Radyo',
      category: _e,
      price: 130,
      action: HomeAction.music,
    ),
    ShopItem(
      id: 'computer',
      name: 'Bilgisayar',
      category: _e,
      price: 230,
      action: HomeAction.play,
      scale: 1.2,
    ),
    ShopItem(
      id: 'game_console',
      name: 'Oyun Konsolu',
      category: _e,
      price: 200,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'speaker',
      name: 'Hoparlör',
      category: _e,
      price: 140,
      action: HomeAction.music,
    ),
    ShopItem(
      id: 'robot',
      name: 'Yardımcı Robot',
      category: _e,
      price: 280,
      action: HomeAction.play,
      scale: 1.1,
    ),
    ShopItem(id: 'desk_lamp', name: 'Masa Lambası', category: _e, price: 90),
    ShopItem(id: 'fan', name: 'Pervane Vantilatör', category: _e, price: 100),
    ShopItem(
      id: 'camera',
      name: 'Fotoğraf Makinesi',
      category: _e,
      price: 150,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'record_player',
      name: 'Pikap',
      category: _e,
      price: 170,
      action: HomeAction.music,
    ),
    // Oyuncaklar
    ShopItem(
      id: 'toy_dolphin',
      name: 'Oyuncak Yunus',
      category: _t,
      price: 100,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'beach_ball',
      name: 'Renkli Top',
      category: _t,
      price: 80,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'plush_crab',
      name: 'Peluş Yengeç',
      category: _t,
      price: 110,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'toy_blocks',
      name: 'Harf Blokları',
      category: _t,
      price: 90,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'kite',
      name: 'Balık Uçurtma',
      category: _t,
      price: 120,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'toy_submarine',
      name: 'Oyuncak Denizaltı',
      category: _t,
      price: 140,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'seahorse_rocker',
      name: 'Sallanan Denizatı',
      category: _t,
      price: 180,
      action: HomeAction.play,
      scale: 1.2,
    ),
    ShopItem(
      id: 'toy_drum',
      name: 'Davul',
      category: _t,
      price: 110,
      action: HomeAction.music,
    ),
    ShopItem(
      id: 'spinning_top',
      name: 'Topaç',
      category: _t,
      price: 80,
      action: HomeAction.play,
    ),
    ShopItem(
      id: 'rubber_duck',
      name: 'Lastik Ördek',
      category: _t,
      price: 70,
      action: HomeAction.bath,
    ),
    ShopItem(
      id: 'toy_train',
      name: 'Oyuncak Tren',
      category: _t,
      price: 160,
      action: HomeAction.play,
      scale: 1.2,
    ),
    // Dekorasyon
    ShopItem(id: 'shell_lamp', name: 'Kabuk Lamba', category: _d, price: 100),
    ShopItem(id: 'pearl_clock', name: 'İnci Saat', category: _d, price: 120),
    ShopItem(id: 'sea_plant', name: 'Su Bitkisi', category: _d, price: 80),
    ShopItem(
      id: 'fish_painting',
      name: 'Balık Tablosu',
      category: _d,
      price: 130,
    ),
    ShopItem(
      id: 'aquarium',
      name: 'Akvaryum',
      category: _d,
      price: 200,
      action: HomeAction.watch,
      scale: 1.2,
    ),
    ShopItem(id: 'flower_vase', name: 'Çiçekli Vazo', category: _d, price: 90),
    ShopItem(id: 'wall_mirror', name: 'Yıldız Ayna', category: _d, price: 120),
    ShopItem(
      id: 'star_garland',
      name: 'Yıldız Süs',
      category: _d,
      price: 100,
      scale: 1.3,
    ),
    ShopItem(id: 'trophy', name: 'Altın Kupa', category: _d, price: 150),
    ShopItem(id: 'globe', name: 'Dünya Küresi', category: _d, price: 140),
    ShopItem(
      id: 'treasure_chest',
      name: 'Hazine Sandığı',
      category: _d,
      price: 180,
    ),
    // Kıyafetler
    ShopItem(
      id: 'captain_hat',
      name: 'Kaptan Şapkası',
      category: _c,
      price: 150,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'crown',
      name: 'Mercan Taç',
      category: _c,
      price: 250,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'party_hat',
      name: 'Parti Şapkası',
      category: _c,
      price: 90,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'pirate_hat',
      name: 'Korsan Şapkası',
      category: _c,
      price: 170,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'flower_crown',
      name: 'Çiçek Taç',
      category: _c,
      price: 130,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'beanie',
      name: 'Ponponlu Bere',
      category: _c,
      price: 100,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'headphones',
      name: 'Kulaklık',
      category: _c,
      price: 160,
      slot: ClothingSlot.head,
    ),
    ShopItem(
      id: 'sunglasses',
      name: 'Güneş Gözlüğü',
      category: _c,
      price: 110,
      slot: ClothingSlot.eyes,
    ),
    ShopItem(
      id: 'round_glasses',
      name: 'Yuvarlak Gözlük',
      category: _c,
      price: 100,
      slot: ClothingSlot.eyes,
    ),
    ShopItem(
      id: 'heart_glasses',
      name: 'Kalpli Gözlük',
      category: _c,
      price: 140,
      slot: ClothingSlot.eyes,
    ),
    ShopItem(
      id: 'bow_tie',
      name: 'Papyon',
      category: _c,
      price: 80,
      slot: ClothingSlot.neck,
    ),
    ShopItem(
      id: 'scarf',
      name: 'Çizgili Atkı',
      category: _c,
      price: 110,
      slot: ClothingSlot.neck,
    ),
    ShopItem(
      id: 'pearl_necklace',
      name: 'İnci Kolye',
      category: _c,
      price: 180,
      slot: ClothingSlot.neck,
    ),
    // Bahçe
    ShopItem(
      id: 'palm_tree',
      name: 'Palmiye',
      category: _g,
      price: 170,
      scale: 1.6,
    ),
    ShopItem(
      id: 'flower_bed',
      name: 'Çiçek Tarhı',
      category: _g,
      price: 110,
      scale: 1.3,
    ),
    ShopItem(
      id: 'garden_bench',
      name: 'Bahçe Bankı',
      category: _g,
      price: 150,
      action: HomeAction.sleep,
      scale: 1.4,
    ),
    ShopItem(
      id: 'fountain',
      name: 'Fıskiye',
      category: _g,
      price: 230,
      action: HomeAction.bath,
      scale: 1.4,
    ),
    ShopItem(
      id: 'swing',
      name: 'Salıncak',
      category: _g,
      price: 200,
      action: HomeAction.play,
      scale: 1.5,
    ),
    ShopItem(id: 'mailbox', name: 'Posta Kutusu', category: _g, price: 90),
    ShopItem(
      id: 'watering_can',
      name: 'Sulama Kabı',
      category: _g,
      price: 70,
      action: HomeAction.play,
    ),
    ShopItem(id: 'mushroom', name: 'Mantar Lamba', category: _g, price: 100),
    ShopItem(
      id: 'picket_fence',
      name: 'Çit',
      category: _g,
      price: 80,
      scale: 1.4,
    ),
    ShopItem(
      id: 'sandcastle',
      name: 'Kumdan Kale',
      category: _g,
      price: 140,
      action: HomeAction.play,
      scale: 1.2,
    ),
    ShopItem(id: 'garden_lamp', name: 'Bahçe Feneri', category: _g, price: 120),
  ];

  static final Map<String, ShopItem> _byId = {
    for (final item in items) item.id: item,
  };

  static ShopItem? byId(String id) => _byId[id];

  static List<ShopItem> inCategory(ShopCategory c) =>
      items.where((i) => i.category == c).toList();

  /// Önceki sürümdeki ev süsleri → yeni eşya kimlikleri.
  static const legacyDecorations = {
    'shell_lamp': 'shell_lamp',
    'coral_chair': 'coral_chair',
    'toy_dolphin': 'toy_dolphin',
    'pearl_clock': 'pearl_clock',
    'plant': 'sea_plant',
  };
}
