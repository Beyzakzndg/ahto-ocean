import 'package:material_ui/material_ui.dart';

enum MiniGameKind {
  bubbleBattle,
  whaleBrushing,
  turtleCleaning,
  treasureHunt,
  fishRescue,
  oceanKitchen,
  dolphinRace,
  bigRace,
  // Mercan Krallığı
  crabCatch,
  pearlCollect,
  starMatch,
  coralPainting,
  fishFeeding,
  jellyDance,
  shellPuzzle,
  coralGarden,
  // Bakım Merkezi
  dolphinDoctor,
  sharkTeeth,
}

class OceanRegion {
  const OceanRegion({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.kind,
    required this.color,
    required this.icon,
  });

  final int id;
  final String title;
  final String subtitle;
  final MiniGameKind kind;
  final Color color;
  final IconData icon;
}

const oceanRegions = <OceanRegion>[
  OceanRegion(
    id: 1,
    title: 'Baloncuk Mercanları',
    subtitle: 'Renkli baloncuklarla arkadaşlarını kurtar',
    kind: MiniGameKind.bubbleBattle,
    color: Color(0xFF54D9D0),
    icon: Icons.bubble_chart_rounded,
  ),
  OceanRegion(
    id: 2,
    title: 'Balina Körfezi',
    subtitle: 'Orkanın dişlerini pırıl pırıl yap',
    kind: MiniGameKind.whaleBrushing,
    color: Color(0xFF78B7FF),
    icon: Icons.water_rounded,
  ),
  OceanRegion(
    id: 3,
    title: 'Kaplumbağa Adası',
    subtitle: 'Yosunları temizle, köpürt ve durula',
    kind: MiniGameKind.turtleCleaning,
    color: Color(0xFF70CF78),
    icon: Icons.spa_rounded,
  ),
  OceanRegion(
    id: 4,
    title: 'Batık Korsan Gemisi',
    subtitle: 'Harita parçalarını ve gizli anahtarı bul',
    kind: MiniGameKind.treasureHunt,
    color: Color(0xFFB58BE8),
    icon: Icons.key_rounded,
  ),
  OceanRegion(
    id: 5,
    title: 'Kayıp Balıklar Vadisi',
    subtitle: 'Yavru balıkları annelerine götür',
    kind: MiniGameKind.fishRescue,
    color: Color(0xFFFF8CA5),
    icon: Icons.set_meal_rounded,
  ),
  OceanRegion(
    id: 6,
    title: 'Okyanus Mutfağı',
    subtitle: 'Malzemeleri karıştır, süsle ve servis et',
    kind: MiniGameKind.oceanKitchen,
    color: Color(0xFFFFC65B),
    icon: Icons.restaurant_rounded,
  ),
  OceanRegion(
    id: 7,
    title: 'Yunus Yarış Parkuru',
    subtitle: 'Halkalardan geç ve akıntıyla hızlan',
    kind: MiniGameKind.dolphinRace,
    color: Color(0xFF6DD5FF),
    icon: Icons.speed_rounded,
  ),
  OceanRegion(
    id: 20,
    title: 'Büyük Okyanus Yarışı',
    subtitle: 'Ahto, balina, orka ve yunus birlikte yarışıyor',
    kind: MiniGameKind.bigRace,
    color: Color(0xFF3FB8E8),
    icon: Icons.flag_rounded,
  ),
  OceanRegion(
    id: 21,
    title: 'Yengeç Yakalama',
    subtitle: 'Kumdan çıkan yengeçlere dokun',
    kind: MiniGameKind.crabCatch,
    color: Color(0xFFFF8A65),
    icon: Icons.beach_access_rounded,
  ),
  OceanRegion(
    id: 22,
    title: 'İnci Toplama',
    subtitle: 'Ahto ile yüz, incileri topla',
    kind: MiniGameKind.pearlCollect,
    color: Color(0xFFB39DDB),
    icon: Icons.circle_rounded,
  ),
  OceanRegion(
    id: 23,
    title: 'Deniz Yıldızı Eşleştirme',
    subtitle: 'Kartları çevir, eşleri bul',
    kind: MiniGameKind.starMatch,
    color: Color(0xFFFFB347),
    icon: Icons.star_rounded,
  ),
  OceanRegion(
    id: 24,
    title: 'Mercan Boyama',
    subtitle: 'Renk seç, resme dokun',
    kind: MiniGameKind.coralPainting,
    color: Color(0xFFFF6B8B),
    icon: Icons.palette_rounded,
  ),
  OceanRegion(
    id: 25,
    title: 'Balık Besleme',
    subtitle: 'Suya dokun, balıkları doyur',
    kind: MiniGameKind.fishFeeding,
    color: Color(0xFF4FC3F7),
    icon: Icons.set_meal_rounded,
  ),
  OceanRegion(
    id: 26,
    title: 'Denizanası Dansı',
    subtitle: 'Dansı izle, aynı sırayla dokun',
    kind: MiniGameKind.jellyDance,
    color: Color(0xFF9B8CFF),
    icon: Icons.music_note_rounded,
  ),
  OceanRegion(
    id: 27,
    title: 'Kabuk Bulmaca',
    subtitle: 'Kabukları aynı şekle sürükle',
    kind: MiniGameKind.shellPuzzle,
    color: Color(0xFFFF8FB1),
    icon: Icons.extension_rounded,
  ),
  OceanRegion(
    id: 28,
    title: 'Mercan Bahçesi',
    subtitle: 'Tohum dik, sula, büyüt',
    kind: MiniGameKind.coralGarden,
    color: Color(0xFF4FD1C5),
    icon: Icons.local_florist_rounded,
  ),
  OceanRegion(
    id: 29,
    title: 'Yunus Doktoru',
    subtitle: 'Parlayan aleti hastaya götür',
    kind: MiniGameKind.dolphinDoctor,
    color: Color(0xFF6FD3FF),
    icon: Icons.medical_services_rounded,
  ),
  OceanRegion(
    id: 30,
    title: 'Köpek Balığı Diş Bakımı',
    subtitle: 'Takılanları çıkar, dişleri parlat',
    kind: MiniGameKind.sharkTeeth,
    color: Color(0xFF8FAFC6),
    icon: Icons.cleaning_services_rounded,
  ),
];
