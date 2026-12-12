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
];
